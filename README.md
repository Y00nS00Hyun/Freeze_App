# 🚨 FREEZE!

**청각장애인에게 위험한 소리를 진동과 화면으로 알려주는 웨어러블**

중앙대학교 다학제 융합 IoT 가전분야 캡스톤디자인 · Flutter 앱 레포지토리<br>
🏆 2025 CAU 공학학술제 공과대학장상 수상<br>
🏆 2025 다학제 융합 IoT 가전분야 캡스톤 디자인 경진대회 창의ICT공과대학장상 수상<br>
📄 특허 출원

<!--
앱 화면을 docs/images/ 폴더에 올린 뒤, 이 주석의 시작과 끝 표시를 지우면 아래 표가 보입니다.

| 대기 | 위험 감지 | 음성 자막 | 후방 영상 |
|:---:|:---:|:---:|:---:|
| <img src="docs/images/idle.png" width="180" alt="대기 화면"> | <img src="docs/images/danger.png" width="180" alt="위험 감지 화면"> | <img src="docs/images/speech.png" width="180" alt="음성 자막 화면"> | <img src="docs/images/gallery.png" width="180" alt="후방 영상 화면"> |
-->

<br>

## 💡 개발 배경

국내 청각장애인은 약 45만 명으로, 지체장애에 이어 두 번째로 많은 장애 유형입니다.<br>
보청기는 소리를 키워주지만, 그 소리가 위험한 신호인지는 알려주지 않습니다.

| 기존 보청기 | FREEZE! |
|---|---|
| 주변 소리를 증폭 | **위험한 소리를 구분**해 알림 |
| 소리로 전달 | **진동, 화면, 글자**로 전달 |

출처: 보건복지부, 2025년도 등록장애인 현황 통계

<br>

## 🧭 동작 흐름

| 1. 수집 | 2. 분석 | 3. 전송 | 4. 알림 |
|:---:|:---:|:---:|:---:|
| 마이크와 카메라로<br>주변 상황 수집 | AI가 위험음, 음성,<br>후방 차량을 구분 | 분석 결과를 앱에<br>실시간으로 전송 | 진동과 앱 화면으로<br>위험 전달 |

<br>

## 📱 앱 주요 기능

| 기능 | 설명 |
|---|---|
| **위험음 알림** | 사이렌, 화재경보, 차량 경적을 감지하면 화면과 푸시 알림으로 표시 |
| **방향 표시** | 소리가 난 방향을 나침반 모양으로 표시 |
| **음성 자막** | 주변 사람의 말을 글자로 변환해 표시 |
| **후방 영상 기록** | 후방 카메라로 기록한 자료를 날짜별로 확인하고 다운로드 |

<br>

## 🔧 핵심 구현

| 과제 | 해결 방법 | 기술 |
|---|---|---|
| 위험 알림이 금방 사라지면 놓칠 수 있음 | 위험 상태를 7초 동안 유지하고 일반 소리로 덮어쓰지 않음 | Timer |
| 서버 연결이 끊기면 알림을 받을 수 없음 | 3초 뒤 자동으로 다시 연결하고 연결 상태를 화면에 표시 | WebSocket |
| 이벤트마다 데이터 형식이 다름 | 위험음, 음성, 영상으로 구분해 정해진 모델로 변환 | Dart 모델 |
| 웹과 모바일의 연결 방식이 다름 | 플랫폼별 연결 코드를 분리해 같은 화면 코드를 사용 | 조건부 import |

<br>

## 🏗️ 시스템 구조

```mermaid
flowchart LR
    Mic["마이크<br/>ReSpeaker"] --> Pi["Raspberry Pi<br/>AI 분석"]
    Cam["후방 카메라<br/>Camera V3"] --> Pi
    Pi -->|분석 결과| EC2["서버<br/>FastAPI · AWS EC2"]
    EC2 -->|WebSocket| App["앱<br/>Flutter"]
    Pi -->|무선 통신| ESP["ESP32<br/>진동 모터"]
```

| AI 모델 | 역할 |
|---|---|
| **YAMNet** | 주변 소리를 분류해 사이렌, 화재경보, 차량 경적을 감지 |
| **Whisper** | 사람의 말을 글자로 변환 |
| **YOLOv8** | 후방 카메라 영상에서 사람과 차량을 인식 |

<br>

## 🛠️ 기술 스택

| 영역 | 기술 |
|---|---|
| **앱** | ![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white) ![Dart](https://img.shields.io/badge/Dart-0175C2?style=flat-square&logo=dart&logoColor=white) ![WebSocket](https://img.shields.io/badge/WebSocket-4B5563?style=flat-square) |
| **서버** | ![FastAPI](https://img.shields.io/badge/FastAPI-009688?style=flat-square&logo=fastapi&logoColor=white) ![AWS EC2](https://img.shields.io/badge/AWS%20EC2-FF9900?style=flat-square) |
| **AI** | ![YAMNet](https://img.shields.io/badge/YAMNet-FF6F00?style=flat-square&logo=tensorflow&logoColor=white) ![Whisper](https://img.shields.io/badge/Whisper-412991?style=flat-square) ![YOLOv8](https://img.shields.io/badge/YOLOv8-111F68?style=flat-square&logo=ultralytics&logoColor=white) |
| **하드웨어** | ![Raspberry Pi](https://img.shields.io/badge/Raspberry%20Pi-A22846?style=flat-square&logo=raspberrypi&logoColor=white) ![ESP32](https://img.shields.io/badge/ESP32-E7352C?style=flat-square&logo=espressif&logoColor=white) ![ReSpeaker](https://img.shields.io/badge/ReSpeaker-4B5563?style=flat-square) |

<br>

## 🏆 수상

| 상훈 | 대회 | 일자 |
|---|---|:---:|
| **공과대학장상** | 2025 CAU 공학학술제 | 2025.12.05 |
| **창의ICT공과대학장상** | 다학제 융합 IoT 가전분야 캡스톤 디자인 경진대회 본선 | 2025.09.26 |
| **우수상** | 다학제 융합 IoT 가전분야 캡스톤 디자인 경진대회 아이디어 평가회 | 2025.09.26 |

<br>

## 🚀 실행 방법

Dart 3.8.1 이상이 포함된 Flutter SDK가 필요합니다.

```bash
flutter pub get
flutter run -d chrome     # 웹
flutter run -d android    # Android
```

서버 주소는 [`lib/main.dart`](lib/main.dart)의 `EventViewerPage(endpoint: ...)`에서 변경합니다.

<details>
<summary><b>배포용 빌드</b></summary>

<br>

```bash
flutter build apk    # Android
flutter build web    # 웹
```

</details>

<details>
<summary><b>폴더 구조</b></summary>

<br>

```
lib/
├── main.dart     # 앱 시작점, 테마
├── models/       # 서버에서 받은 데이터를 이벤트 모델로 변환
├── services/     # WebSocket 연결, 푸시 알림
├── pages/        # 메인 화면, 후방 영상 화면
├── widgets/      # 위험음 카드, 음성 자막, 영상 카드
├── theme/        # 색상과 디자인 설정
└── utils/        # 날짜와 파일명 변환
```

</details>
