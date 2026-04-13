# Mother macOS Agent Guide

## 목적
- webhook 기반 할 일 앱과 Mac 전용 벌칙(AppKit, Kakao bridge, GIF overlay)을 유지보수합니다.

## 빠른 시작
- `swift build`
- `swift test`
- `swift run MotherMacApp`
- `scripts/build-app.sh`

## 기본 작업 순서
1. `README.md`와 `docs/changes/`를 읽고 현재 상태를 파악합니다.
2. `swift build`, `swift test` 기준선을 확인합니다.
3. 코어(`Sources/MotherCore`)와 AppKit(`Sources/MotherMacApp`) 변경을 분리합니다.
4. 문서와 스크립트를 같이 갱신합니다.

## 완료 조건
- AppKit 앱이 빌드됨
- `swift test` 통과
- README와 docs 반영
- packaging script 동작 확인

## 주의 경로
- `Sources/MotherCore/MotherAPIClient.swift`: webhook 계약 변경 금지
- `Sources/MotherMacApp/OverlayStormController.swift`: overlay window 동작 변경 시 Spaces/fullscreen 확인
- `Sources/MotherCore/KakaoCLIBridge.swift`: 외부 CLI 계약 변경 시 README도 같이 수정

## 금지 사항
- sibling 절대 경로를 런타임 필수 의존으로 추가하지 말 것
- proof gate를 사용자가 쉽게 닫을 수 있게 만들지 말 것
- device-required task에 overlay 벌칙을 강제로 추천하지 말 것
