# 2026-04-13: Mother macOS Bootstrap

## 배경
Android `마더`와 짝을 이루는 macOS 앱 저장소가 비어 있었고, 동일한 webhook task 흐름과 Mac 전용 벌칙을 제공할 필요가 있었습니다.

## 목표
- Swift + AppKit 기반의 standalone macOS 앱을 부트스트랩
- webhook task CRUD, 로컬 벌칙 저장, Kakao bridge, GIF overlay, proof gate 구현
- 한국어 README, AGENTS, CI, packaging script 정비

## 변경 내용
- `MotherCore` 라이브러리 타깃 추가
- `MotherMacApp` AppKit 실행 타깃 추가
- webhook client, selector, JSON store, Kakao CLI bridge 구현
- 메인 창, task editor, settings, overdue proof gate, overlay storm 구현
- `scripts/build-app.sh` 및 GitHub Actions CI 추가

## 설계 이유
- 코어와 AppKit UI를 분리해 테스트와 유지보수를 쉽게 했습니다.
- Kakao 자동화는 sibling repo 직접 의존 대신 `katalk-ax` CLI bridge로 분리해 런타임 경계를 명확히 했습니다.
- overlay는 punishment 목적에 필요한 최소 구현만 유지했습니다.

## 영향 범위
- 새 macOS 저장소 전체

## 검증 방법
- `swift build`
- `swift test`
- `scripts/build-app.sh`

## 남은 한계
- `katalk-ax` 설치와 접근성 권한은 외부 전제 조건입니다.
- overlay 애니메이션은 punishment 목적의 최소 구현입니다.

## 후속 과제
- AppKit UI polishing
- Kakao bridge 진단 강화
- overlay 속도/배치 옵션 추가
