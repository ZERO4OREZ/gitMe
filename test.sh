#!/bin/sh
set -eu
tool="$PWD/gitme"
HOME=$(mktemp -d)
export HOME GIT_CONFIG_NOSYSTEM=1
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
git init -q
git config --global user.name Default
git config --global user.email default@example.org
printf 'Hub Name\n \ninvalid\nh@example.org\nhub\nGitee Name\ng@example.org\ngee\n' | "$tool" setup
"$tool" enable
"$tool" enable
check() {
    actual=$(git var GIT_AUTHOR_IDENT)
    echo "$actual"
    test "${actual%% <*}" = "$1"
}
check Default
git remote add origin git@github.com:team/repo.git
check 'Hub Name'
git commit -qm first --allow-empty
test "$(git log -1 --format=%ae)" = h@example.org
git remote add second https://gitee.com/team/repo.git
if git commit -qm mixed --allow-empty 2>/dev/null; then exit 1; fi
"$tool" use gitee
check 'Gitee Name'
git remote remove origin
"$tool" use auto
check 'Gitee Name'
test "$(git config --get-urlmatch credential.username https://gitee.com/team/repo.git)" = gee
git remote set-url second ssh://git@github.com:22/team/repo.git
check 'Hub Name'
git remote set-url second https://github.com.example.org/team/repo
check Default
git remote set-url second https://github.com/team/repo
git config --local user.name Local
check Local
git config --unset user.name
check 'Hub Name'
"$tool" disable
check Default
touch hubkey geekey
"$tool" ssh github hubkey
"$tool" ssh gitee geekey
printf 'Include %s/.config/gitme/*.ssh\nHost *\n' "$HOME" > sshconfig
for host in github.com gitee.com; do
    case $host in github.com) key=hubkey ;; *) key=geekey ;; esac
    test "$(ssh -G -F sshconfig git@$host 2>/dev/null | grep '^identityfile ')" = "identityfile $(pwd -P)/$key"
done
mkdir -p .ssh
echo 'Host existing' > .ssh/config
ssh-keygen -q -t ed25519 -N '' -f .ssh/gitme_github
mkdir bin
export PATH="$HOME/bin:$PATH"
cat > bin/ssh <<'EOF'
#!/bin/sh
echo "$*" >> calls
if [ "$MODE" = offline ]; then echo 'Connection timed out'; exit 255; fi
if [ "$MODE" = new ] && [ "$(wc -l < calls)" -le 2 ]; then
    echo 'Permission denied (publickey).'; exit 255
fi
if [ "$MODE" = gitee ]; then
    printf "Hi \033[36;01m%s(@%s)\033[0m! You've \033[32msuccessfully\033[0m authenticated, but GITEE.COM does not provide shell access.\n" "$DISPLAY_NAME" "$ACCOUNT"
    exit 0
fi
echo "Hi $ACCOUNT! You've successfully authenticated, but GitHub does not provide shell access."
exit 1
EOF
cat > bin/pbcopy <<'EOF'
#!/bin/sh
cat > clipboard
EOF
cat > bin/open <<'EOF'
#!/bin/sh
echo "$1" > page
EOF
chmod +x bin/*
export ACCOUNT=hub MODE=ok
"$tool" ssh github | grep '保留现有配置'
test "$(cat .ssh/config)" = 'Host existing'
export MODE=new
: > calls
printf '\n' | "$tool" ssh github | grep '登录验证成功'
if [ "$(uname)" = Darwin ]; then
    test "$(cat page)" = https://github.com/settings/keys
    test "$(cat clipboard)" = "$(ssh-keygen -y -f .ssh/gitme_github)"
fi
test "$(grep -c '^Include' .ssh/config)" = 1
grep 'Host existing' .ssh/config
export MODE=ok ACCOUNT=other
if "$tool" ssh github >log 2>&1; then exit 1; fi
grep '未切换' log
export MODE=offline
if "$tool" ssh gitee >log 2>&1; then exit 1; fi
test ! -e .ssh/gitme_gitee
cat > bin/ssh-keygen <<'EOF'
#!/bin/sh
exec /usr/bin/ssh-keygen -N '' "$@"
EOF
chmod +x bin/ssh-keygen
: > calls
export MODE=new ACCOUNT=gee
sed -i.bak 's/-le 2/-le 1/' bin/ssh
printf '\n' | "$tool" ssh gitee | grep '登录验证成功'
test -f .ssh/gitme_gitee.pub
test "$(grep -c '^Include' .ssh/config)" = 1
export MODE=gitee ACCOUNT=demo-user DISPLAY_NAME=demo-user
git config -f .config/gitme/gitee.gitconfig credential.https://gitee.com.username demo-user
"$tool" ssh gitee | grep '已登录 demo-user'
export DISPLAY_NAME='其他昵称'
"$tool" ssh gitee | grep '已登录 demo-user'
export DISPLAY_NAME=demo-user ACCOUNT=other
if "$tool" ssh gitee >log 2>&1; then exit 1; fi
grep '实际为 other' log
