#!/usr/bin/env bash
set -euo pipefail

APP_PATH="/Applications/Google Chrome.app"
LAUNCHER_PATH="/Applications/Chrome Fixed.app"
PROFILE_PATH="$HOME/Desktop/DisableChromeUpdate.mobileconfig"
HOSTS_FILE="/etc/hosts"
HOSTS_START="# >>> chrome-freeze"
HOSTS_END="# <<< chrome-freeze"

USER_LOCKS=(
  "$HOME/Library/Application Support/Google/GoogleUpdater"
  "$HOME/Library/Google/GoogleSoftwareUpdate"
  "$HOME/Library/LaunchAgents/com.google.GoogleUpdater.wake.plist"
  "$HOME/Library/LaunchAgents/com.google.keystone.agent.plist"
  "$HOME/Library/LaunchAgents/com.google.keystone.xpcservice.plist"
)

SYSTEM_LOCKS=(
  "/Library/Application Support/Google/GoogleUpdater"
  "/Library/Google/GoogleSoftwareUpdate"
)

BLOCK_DOMAINS=(
  "update.googleapis.com"
  "tools.google.com"
  "dl.google.com"
  "edgedl.me.gvt1.com"
  "redirector.gvt1.com"
)

die() {
  echo "오류: $1" >&2
  exit 1
}

require_macos() {
  [[ "$(uname -s)" == "Darwin" ]] || die "macOS 전용 스크립트입니다."
}

is_chrome_running() {
  pgrep -f "Google Chrome.app/Contents/MacOS/Google Chrome" >/dev/null 2>&1
}

get_chrome_version() {
  if [[ -f "$APP_PATH/Contents/Info.plist" ]]; then
    defaults read "$APP_PATH/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null || true
  fi
}

cmd_clean() {
  require_macos
  if is_chrome_running; then
    die "Chrome이 실행 중입니다. Cmd+Q로 완전히 종료한 뒤 다시 실행하세요."
  fi

  local uid_num
  uid_num="$(id -u)"

  echo "[1/3] 백그라운드 업데이터 에이전트 해제 중..."
  launchctl bootout "gui/${uid_num}/com.google.GoogleUpdater.wake" 2>/dev/null || true
  launchctl bootout "gui/${uid_num}" "$HOME/Library/LaunchAgents/com.google.GoogleUpdater.wake.plist" 2>/dev/null || true
  launchctl bootout "gui/${uid_num}" "$HOME/Library/LaunchAgents/com.google.keystone.agent.plist" 2>/dev/null || true
  launchctl bootout "gui/${uid_num}" "$HOME/Library/LaunchAgents/com.google.keystone.xpcservice.plist" 2>/dev/null || true

  defaults delete com.google.Chrome 2>/dev/null || true
  defaults delete com.google.Keystone.Agent 2>/dev/null || true

  echo "[2/3] 기존 잠금 해제 및 Chrome 파일 삭제 중..."
  for f in "${USER_LOCKS[@]}"; do
    chflags nouchg "$f" 2>/dev/null || true
  done

  rm -rf "$APP_PATH"
  rm -rf "$LAUNCHER_PATH"
  rm -rf "$HOME/Applications/Chrome Apps.localized"
  rm -rf "$HOME/Library/Application Support/Google/Chrome"
  rm -rf "$HOME/Library/Application Support/Google/GoogleUpdater"
  rm -rf "$HOME/Library/Application Support/Google/RLZ"
  rmdir "$HOME/Library/Application Support/Google" 2>/dev/null || true
  rm -rf "$HOME/Library/Google/GoogleSoftwareUpdate"
  rm -f "$HOME/Library/Google/Google Chrome Brand.plist"
  rmdir "$HOME/Library/Google" 2>/dev/null || true
  rm -rf "$HOME/Library/Caches/Google/Chrome"
  rmdir "$HOME/Library/Caches/Google" 2>/dev/null || true
  rm -rf "$HOME/Library/Caches/com.google.GoogleUpdater"
  rm -rf "$HOME/Library/Caches/com.apple.nsurlsessiond/Downloads/com.google.Chrome"
  rm -rf "$HOME/Library/HTTPStorages/com.google.GoogleUpdater"
  rm -f "$HOME/Library/HTTPStorages/com.google.GoogleUpdater.binarycookies"
  rm -rf "$HOME/Library/Saved Application State/com.google.Chrome.savedState"
  rm -f "$HOME/Library/LaunchAgents/com.google.GoogleUpdater.wake.plist"
  rm -f "$HOME/Library/LaunchAgents/com.google.keystone.agent.plist"
  rm -f "$HOME/Library/LaunchAgents/com.google.keystone.xpcservice.plist"
  rm -f "$HOME/Library/Preferences/com.google.Chrome.plist"
  rm -f "$HOME/Library/Preferences/com.google.Keystone.Agent.plist"

  echo "[3/3] 삭제 완료. 공식 링크에서 Chrome 150 DMG를 받아 /Applications에 복사하세요."
  echo "공식 링크: https://dl.google.com/dl/chrome/mac/legacy12/GGRO/googlechrome.dmg"
}

write_mobileconfig() {
  local version_prefix="$1"
  local uuid1 uuid2 uuid3
  uuid1="$(uuidgen)"
  uuid2="$(uuidgen)"
  uuid3="$(uuidgen)"

  cat <<EOF > "$PROFILE_PATH"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>PayloadContent</key>
    <array>
        <dict>
            <key>PayloadDisplayName</key>
            <string>Google Software Update Block</string>
            <key>PayloadEnabled</key>
            <true/>
            <key>PayloadIdentifier</key>
            <string>local.chrome.keystone.block</string>
            <key>PayloadType</key>
            <string>com.google.Keystone</string>
            <key>PayloadUUID</key>
            <string>${uuid1}</string>
            <key>PayloadVersion</key>
            <integer>1</integer>
            <key>updatePolicies</key>
            <dict>
                <key>global</key>
                <dict>
                    <key>UpdateDefault</key>
                    <integer>3</integer>
                </dict>
                <key>com.google.Chrome</key>
                <dict>
                    <key>UpdateDefault</key>
                    <integer>3</integer>
                    <key>TargetVersionPrefix</key>
                    <string>${version_prefix}</string>
                </dict>
            </dict>
        </dict>
        <dict>
            <key>PayloadDisplayName</key>
            <string>Google Chrome Policies</string>
            <key>PayloadEnabled</key>
            <true/>
            <key>PayloadIdentifier</key>
            <string>local.chrome.policies</string>
            <key>PayloadType</key>
            <string>com.google.Chrome</string>
            <key>PayloadUUID</key>
            <string>${uuid2}</string>
            <key>PayloadVersion</key>
            <integer>1</integer>
            <key>SuppressUnsupportedOSWarning</key>
            <true/>
            <key>ComponentUpdatesEnabled</key>
            <false/>
        </dict>
    </array>
    <key>PayloadDisplayName</key>
    <string>Block Chrome Auto Update</string>
    <key>PayloadIdentifier</key>
    <string>local.chrome.update.block.profile</string>
    <key>PayloadScope</key>
    <string>System</string>
    <key>PayloadType</key>
    <string>Configuration</string>
    <key>PayloadUUID</key>
    <string>${uuid3}</string>
    <key>PayloadVersion</key>
    <integer>1</integer>
</dict>
</plist>
EOF
  plutil -lint "$PROFILE_PATH" >/dev/null
}

update_hosts_block() {
  local tmp_file
  tmp_file="$(mktemp)"

  if [[ ! -f "${HOSTS_FILE}.bak.chrome-freeze" ]]; then
    sudo cp "$HOSTS_FILE" "${HOSTS_FILE}.bak.chrome-freeze"
  fi

  awk -v s="$HOSTS_START" -v e="$HOSTS_END" '
    $0 == s { skip=1; next }
    $0 == e { skip=0; next }
    !skip { print }
  ' "$HOSTS_FILE" > "$tmp_file"

  {
    echo "$HOSTS_START"
    for d in "${BLOCK_DOMAINS[@]}"; do
      echo "127.0.0.1 $d"
      echo "::1 $d"
    done
    echo "$HOSTS_END"
  } >> "$tmp_file"

  sudo cp "$tmp_file" "$HOSTS_FILE"
  sudo chmod 644 "$HOSTS_FILE"
  rm -f "$tmp_file"

  sudo dscacheutil -flushcache
  sudo killall -HUP mDNSResponder 2>/dev/null || true
}

cmd_apply() {
  require_macos
  [[ -d "$APP_PATH" ]] || die "$APP_PATH 이 없습니다. 먼저 Chrome을 설치하세요."
  if is_chrome_running; then
    die "Chrome이 실행 중입니다. Cmd+Q로 종료한 뒤 다시 실행하세요."
  fi

  local ver major_prefix
  ver="$(get_chrome_version)"
  [[ -n "$ver" ]] || die "Chrome 버전을 읽을 수 없습니다."
  major_prefix="${ver%%.*}.";

  echo "[1/5] 감지된 Chrome 버전: $ver"
  echo "[2/5] 사용자 영역 업데이터 경로 잠금 중..."
  mkdir -p "$HOME/Library/Application Support/Google" "$HOME/Library/Google" "$HOME/Library/LaunchAgents"
  for f in "${USER_LOCKS[@]}"; do
    chflags nouchg "$f" 2>/dev/null || true
    rm -rf "$f"
    touch "$f"
    chmod 000 "$f"
    chflags uchg "$f"
  done

  echo "[3/5] 관리자 권한으로 시스템 업데이터 잠금 및 /etc/hosts 차단 중..."
  sudo -v
  for f in "${SYSTEM_LOCKS[@]}"; do
    sudo mkdir -p "$(dirname "$f")"
    sudo chflags noschg,nouchg "$f" 2>/dev/null || true
    sudo rm -rf "$f"
    sudo touch "$f"
    sudo chmod 000 "$f"
    sudo chflags schg "$f"
  done
  update_hosts_block

  echo "[4/5] 배너 차단 전용 런처 앱 생성 중..."
  rm -rf "$LAUNCHER_PATH"
  osacompile -o "$LAUNCHER_PATH" -e 'do shell script "open -a \"/Applications/Google Chrome.app\" --args --disable-features=OutdatedBuildDetector"'
  if [[ -f "$APP_PATH/Contents/Resources/app.icns" ]]; then
    cp "$APP_PATH/Contents/Resources/app.icns" "$LAUNCHER_PATH/Contents/Resources/applet.icns"
  fi

  echo "[5/5] 정책 프로파일 생성 중..."
  write_mobileconfig "$major_prefix"
  open "$PROFILE_PATH"

  echo ""
  echo "자동 작업이 끝났습니다. 직접 처리할 항목 2가지만 남았습니다:"
  echo "1. 열린 '프로파일' 설정 창에서 'Block Chrome Auto Update'를 설치하세요."
  echo "2. 앞으로 Chrome은 '$LAUNCHER_PATH'로 실행하세요."
}

cmd_status() {
  require_macos
  local ver
  ver="$(get_chrome_version)"
  echo "Chrome 버전: ${ver:-미설치}"

  if is_chrome_running; then
    echo "실행 상태: 실행 중"
    pgrep -fl "Google Chrome.app/Contents/MacOS/Google Chrome" || true
  else
    echo "실행 상태: 미실행"
  fi

  if pgrep -fl "GoogleUpdater|GoogleSoftwareUpdate|keystone" >/dev/null 2>&1; then
    echo "업데이터 프로세스: 실행 중"
  else
    echo "업데이터 프로세스: 없음"
  fi

  if grep -q "$HOSTS_START" "$HOSTS_FILE" 2>/dev/null || grep -q "Block Google Chrome Updates" "$HOSTS_FILE" 2>/dev/null; then
    echo "hosts 차단: 적용됨"
  else
    echo "hosts 차단: 미적용"
  fi

  if [[ -f "/Library/Managed Preferences/com.google.Keystone.plist" && -f "/Library/Managed Preferences/com.google.Chrome.plist" ]]; then
    echo "정책 프로파일: 설치됨"
  else
    echo "정책 프로파일: 미설치"
  fi

  if [[ -d "$LAUNCHER_PATH" ]]; then
    echo "배너 차단 런처: 있음 ($LAUNCHER_PATH)"
  else
    echo "배너 차단 런처: 없음"
  fi
}

cmd_restore() {
  require_macos
  if is_chrome_running; then
    die "Chrome이 실행 중입니다. Cmd+Q로 종료한 뒤 다시 실행하세요."
  fi

  echo "[1/4] 사용자 영역 잠금 해제 중..."
  for f in "${USER_LOCKS[@]}"; do
    chflags nouchg "$f" 2>/dev/null || true
    rm -f "$f"
  done

  echo "[2/4] 관리자 권한으로 시스템 잠금 해제 및 /etc/hosts 복구 중..."
  sudo -v
  for f in "${SYSTEM_LOCKS[@]}"; do
    sudo chflags noschg,nouchg "$f" 2>/dev/null || true
    sudo rm -f "$f"
  done

  local tmp_file
  tmp_file="$(mktemp)"
  awk -v s="$HOSTS_START" -v e="$HOSTS_END" '
    $0 == s { skip=1; next }
    $0 == e { skip=0; next }
    !skip { print }
  ' "$HOSTS_FILE" > "$tmp_file"
  sudo cp "$tmp_file" "$HOSTS_FILE"
  sudo chmod 644 "$HOSTS_FILE"
  rm -f "$tmp_file"
  sudo dscacheutil -flushcache
  sudo killall -HUP mDNSResponder 2>/dev/null || true

  echo "[3/4] 런처 앱 및 생성된 프로파일 파일 삭제 중..."
  rm -rf "$LAUNCHER_PATH"
  rm -f "$PROFILE_PATH"

  echo "[4/4] 복구 완료. 시스템 설정 > 개인정보 보호 및 보안 > 프로파일에서 'Block Chrome Auto Update'가 남아 있다면 직접 제거하세요."
}

usage() {
  cat <<EOF
사용법: $0 <명령>

명령:
  clean     기존 Chrome과 업데이터, 프로필을 완전히 삭제합니다.
  apply     업데이터 잠금, hosts 차단, 런처 생성, 프로파일 생성을 한 번에 처리합니다.
  status    현재 적용 상태를 확인합니다.
  restore   적용했던 차단 설정을 원래대로 되돌립니다.
EOF
}

case "${1:-}" in
  clean)   cmd_clean ;;
  apply)   cmd_apply ;;
  status)  cmd_status ;;
  restore) cmd_restore ;;
  *)       usage; exit 1 ;;
esac
