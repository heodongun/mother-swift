# 마더 macOS

`mother-swift`는 macOS용 네이티브 AppKit 할 일 앱입니다. Android `마더`와 같은 webhook 기반 task CRUD를 유지하면서, Mac에서는 다음 두 가지 벌칙을 제공합니다.

- 책임 파트너 카카오톡 전송
- GIF overlay로 화면 가리기

디바이스가 필요한 목표(예: 코딩, 문서 작성, 공부)는 자동으로 화면 방해형 벌칙을 피하고 사진 인증형 벌칙으로 내려갑니다.

## 핵심 기능

- webhook 기반 할 일 목록 로드/추가/수정/삭제/완료
- task별 자동/수동 벌칙 선택
- overdue 감지 시 punishment trigger + proof gate 실행
- 사진 선택 후 원격 인증 API로 검증
- 책임 파트너 KakaoTalk 전송 연동(`katalk-ax` CLI 필요)
- GIF overlay 20개를 띄워 화면을 강하게 가리는 Mac 전용 벌칙

## 기술 스택

- Swift 6.2
- Swift Package Manager
- AppKit
- Foundation / URLSession
- JSON file store (Application Support)

## 사전 준비

### 필수

- macOS 14+
- Xcode Command Line Tools 또는 Xcode
- 네트워크 연결

### Kakao 벌칙을 쓰려면

이 앱은 KakaoTalk 자동화 로직을 직접 내장하지 않고, `katalk-ax` CLI를 사용합니다. 아래 둘 중 하나를 준비하세요.

1. `katalk-ax`가 PATH에 설치되어 있어야 함
2. 또는 `MOTHER_KATALK_AX_BINARY` 환경 변수로 실행 파일 경로 지정

권장 설치/준비 예시는 원본 프로젝트를 따릅니다.

- 참조 프로젝트: `/Users/Projects/bssm-oss/kakao-talk-auto-bot-mac`
- 해당 프로젝트 README의 접근성 권한/빌드 절차를 먼저 완료하세요.

## 빠른 실행

```bash
swift build
swift run MotherMacApp
```

## 테스트

```bash
swift test
```

## 앱 번들로 빌드

```bash
chmod +x scripts/build-app.sh
scripts/build-app.sh
```

결과물:

- `dist/Mother.app`

## 환경 변수

- `MOTHER_TASKS_BASE_URL`: 기본값 `https://heodongun.com/webhook/mother/tasks`
- `MOTHER_VERIFY_URL`: 기본값 `https://heodongun.com/webhook/mother/verify-photo`
- `MOTHER_KATALK_AX_BINARY`: `katalk-ax` 바이너리 절대 경로

## 설치를 쉽게 하려면

1. `swift build`가 되는지 확인합니다.
2. `scripts/build-app.sh`로 `.app` 번들을 만듭니다.
3. `dist/Mother.app`를 `/Applications` 또는 `~/Applications`로 옮깁니다.
4. 처음 실행합니다.
5. Kakao 벌칙을 쓸 거면 `katalk-ax` 설치 + 접근성 권한을 먼저 준비합니다.
6. 앱의 설정 창에서 책임 파트너 이름, Kakao 방 이름, 템플릿을 저장합니다.

## 폴더 구조

```text
Sources/
  MotherCore/      # webhook client, 로컬 store, selector, Kakao CLI bridge
  MotherMacApp/    # AppKit 앱, 창/벌칙/overlay 구현
Tests/
  MotherCoreTests/ # selector, formatter, store, Kakao bridge 기본 테스트
docs/
  changes/         # 변경 기록
scripts/
  build-app.sh     # .app 번들 생성
```

## 알려진 제한 사항

- Kakao 벌칙은 `katalk-ax`가 설치되어 있고 접근성 권한이 준비된 경우에만 동작합니다.
- GIF overlay는 punishment 전용 구현이며, 일반 데스크톱 펫 앱처럼 세밀한 재생 제어는 아직 없습니다.
- proof gate는 사진 인증 API가 정상 응답해야 완료됩니다.

## 로드맵

- Kakao bridge 상태를 앱 내부에서 더 자세히 진단
- overlay 애니메이션 속도 제어 세분화
- proof gate 및 task editor UI polishing
