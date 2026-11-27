# mac-chrome-freeze

[English](README.md) | **한국어**

**OpenCore Legacy Patcher(OCLP)** 기반 macOS 12·macOS 13 환경에서 Google Chrome을 150 버전으로 고정하고 자동 업데이트, 업데이트 알림, OS 지원 종료 배너를 모두 차단하는 도구입니다.

- **macOS 12**: 지원 종료 경고 배너 숨김
- **macOS 13**: OCLP 패치 그래픽 환경에서 최신 Chrome의 그래픽 깨짐을 피하기 위해 150 버전 유지

> **보안 안내**: 업데이트를 차단하면 이후 보안 패치를 받을 수 없습니다. 구형 macOS 호환성이 필요한 환경에서만 사용하세요.

---

## 공식 Chrome 150 다운로드

반드시 Google 공식 CDN(`dl.google.com`)에서 직접 다운로드하세요.

```text
https://dl.google.com/dl/chrome/mac/legacy12/GGRO/googlechrome.dmg
```

> **참고**: `apply` 단계에서 `dl.google.com` 접속을 차단하므로 DMG 파일은 **작업 전에 미리** 받아 두어야 합니다.

---

## 빠른 시작

```bash
chmod +x chrome-freeze.sh
```

### 1. 기존 Chrome 및 업데이터 완전 삭제

상위 버전에서 쓰던 프로필은 150 버전과 호환되지 않습니다. 로컬에만 저장한 북마크나 비밀번호가 있다면 삭제 전에 동기화 또는 내보내기로 백업하세요.

```bash
./chrome-freeze.sh clean
```

### 2. Chrome 150 설치

다운로드한 `googlechrome.dmg`를 열어 `Google Chrome.app`을 `/Applications`로 복사합니다.

> **주의**: **아직 실행하지 마세요.** 첫 실행 순간 내장 업데이터가 백그라운드에 등록됩니다.

### 3. 다중 차단 적용

```bash
./chrome-freeze.sh apply
```

`apply` 명령이 자동으로 처리하는 항목:
1. 사용자 및 시스템 업데이터 경로를 `0`바이트 빈 파일로 만들고 `chmod 000`과 불변 플래그(`uchg`, `schg`)로 잠금
2. `/etc/hosts` 백업 후 업데이트 서버와 다운로드 CDN 도메인의 IPv4·IPv6 차단
3. 코드 서명을 유지한 채 `--disable-features=OutdatedBuildDetector` 플래그로 실행하는 `/Applications/Chrome Fixed.app` 생성
4. 바탕화면에 `DisableChromeUpdate.mobileconfig` 생성 후 시스템 설정 열기

### 4. 수동 마무리 2단계

1. 시스템 설정 → **개인정보 보호 및 보안** → **프로파일**에서 `Block Chrome Auto Update`를 설치합니다.
2. 앞으로 Chrome은 `/Applications/Chrome Fixed.app`으로 실행합니다.

---

## "조직에서 관리 중" 표시 안내

설치한 `.mobileconfig` 프로파일에는 아래 로컬 정책이 포함됩니다.

- `UpdateDefault = 3` — 자동·수동 업데이트 완전 비활성화
- `TargetVersionPrefix = "150."` — 150 버전대 고정
- `SuppressUnsupportedOSWarning = true` — OS 지원 종료 배너 숨김
- `ComponentUpdatesEnabled = false` — 비필수 컴포넌트 업데이트 차단

Chrome은 정책이 하나라도 적용되면 *"조직에서 관리 중"* 문구를 표시합니다. 외부 제어가 아니며 `chrome://policy`에서 직접 확인할 수 있습니다. 프로파일을 삭제해도 잠금과 hosts 차단은 유지되지만 OS 지원 종료 배너는 다시 뜰 수 있습니다.

---

## 상태 확인 및 원상 복구

현재 상태 확인:

```bash
./chrome-freeze.sh status
```

설정 원상 복구:

```bash
./chrome-freeze.sh restore
```

실행 후 시스템 설정 → **개인정보 보호 및 보안** → **프로파일**에서 `Block Chrome Auto Update`를 제거하세요.

---

## 라이선스 및 법적 고지

- **라이선스**: 이 프로젝트는 [MIT License](LICENSE)를 따릅니다.
- **상표권**: *Google* 및 *Google Chrome*은 Google LLC의 상표이며, *macOS*는 Apple Inc.의 상표입니다.
- **독립성**: 이 프로젝트는 Google LLC 또는 Apple Inc.와 제휴·후원·공식 승인 관계가 없는 독립 도구입니다.
- **면책**: 본 소프트웨어는 어떠한 보증 없이 있는 그대로 제공됩니다.
