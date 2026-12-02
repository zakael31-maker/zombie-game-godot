# Little Nightkin

Android 가로 화면용 Godot 4 성장 RPG의 탐험·동료 육성 테스트 빌드입니다. 게임 UI는 영어이며 플레이스홀더 캐릭터와 탐험 맵은 이 프로젝트용으로 제작했습니다.

## 실행

1. Godot 4.7.2에서 `project.godot`을 가져온 뒤 **F5**로 프로젝트를 실행합니다.
2. 첫 화면 **Featured**에서 롯과 릴리스를 함께 확인할 수 있습니다. **Zombie**, **Vampire**, **Werewolf** 탭에서 종족별 전체 캐릭터를 볼 수 있습니다.
3. **Explore as …**를 눌러 탐험을 시작합니다. PC에서는 **WASD** 또는 **방향키**, 모바일에서는 왼쪽 아래 조이스틱으로 움직입니다. PC 액션 키는 **J** 공격, **K** 물기, **E** 먹기, **F** 대화, **L** 달리기, **C** 기어가기, **R** 휴식입니다. 모바일에서는 HUD 버튼을 사용합니다. Sprout에서 7가지 방향별 PNG 애니메이션을 볼 수 있습니다.
   **Zombie → Rot**와 **Vampire → Lilith**에서는 고딕풍 8방향 외형, 초상화, 대기·걷기·달리기 모션을 확인할 수 있습니다.
4. 숲길을 따라 동쪽으로 가면 **Lantern Village**와 **Briar Hills**, 남쪽 길을 따라가면 **Mosswater Marsh**와 **Moonflower Meadow**가 나옵니다. **Characters** 버튼으로 선택 화면에 돌아갈 수 있습니다.

## 탐험 테스트

- 시작 지점 오른쪽 아래에서 토끼를 만날 수 있습니다. 싸울 수 있는 상대가 가까울 때 **J / Attack**이 나타나며, 상대가 무력화되면 **Bite**와 **Eat** 버튼이 나타납니다. PC에서는 키 안내가, 터치 사용 시에는 조이스틱이 표시됩니다. **J / Attack**으로 가까운 생명체를 쓰러뜨립니다. 대상이 버티고 있으면 **K / Bite**나 **E / Eat**도 공격으로 작동합니다. 무력화 후 K는 감염 동료, E는 먹기입니다. 먹잇감마다 성장 보너스가 다르고 같은 계열을 반복해서 먹으면 외형 특성이 생깁니다. 동료 한도는 `2 + floor(힘 / 4)`입니다.
- **B / Journal**에서 발견한 생명체, 먹은 횟수, 특성, 동료를 봅니다. **I / Fetch prey**는 가까운 약한 먹잇감을 잡아오도록 동료에게 지시합니다. **U / Release last**는 최근 합류한 동료를 놓아줍니다. 동료는 반격하는 상대를 공격해 플레이어를 돕습니다.
- **F**는 가까운 대상 위에 표시된 행동에 사용합니다. 주민과 대화하거나 표지판을 읽고, 오두막에 들어가거나 실내 침대에서 쉬고, 초원의 말을 탈 수 있습니다. 탑승 후 **L / Run**으로 질주하고 **F**로 내립니다.
- **C**는 종족에 따라 좀비의 기어가기, 뱀파이어의 박쥐 비행, 늑대인간의 늑대 변신입니다. 박쥐는 물과 나무를 지나갈 수 있고, 착지하려면 빈 지면이 필요합니다.
- **R / Rest**를 반복해서 누르면 앉기 → 엎드리기 → 눕기 → 일어서기 순으로 바뀝니다. 피격 없이 4초가 지나면 체력이 회복되며, 누워 쉬거나 실내 침대를 사용하면 더 빠릅니다.
- 5분 주기로 낮과 밤이 바뀌며, 미니맵에는 방문한 구역부터 드러납니다. 5초마다 자동 저장되고 **P / Journal → Save**로 바로 저장할 수 있습니다. 다음 실행에서 **Continue**로 이어서 플레이합니다. 캐릭터를 바꾸면 누적 성장과 체력 비율이 유지됩니다. 실내나 비행 중 저장하면 다시 시작할 때 안전한 야외 위치에 서게 됩니다.

PC 기본 창 크기는 1440×810이며 작은 화면에서는 사용할 수 있는 크기에 맞춥니다. Godot 편집기에 게임이 내장되어 실행되는 경우 **Embed Game**을 끄면 별도 창에서 테스트할 수 있습니다. 별도 창에서는 **F11**로 전체화면을 전환합니다.

## Android 디버그 빌드

Godot 버전과 일치하는 Export Templates를 설치합니다. Godot의 **Editor Settings → Export → Android**에서 Android SDK와 OpenJDK 17 경로를 지정합니다. Godot Android 설치 가이드의 SDK 패키지를 설치하고 서명용 디버그 키스토어를 설정합니다.

`build/` 디렉터리를 만든 뒤 **Project → Export → Android → Export Project**에서 **Export With Debug**를 선택해 APK를 생성합니다. 사용한 가로 방향 설정과 APK 프리셋은 프로젝트에 포함되어 있습니다. 프리셋의 패키지 ID `com.zakael31.littlenightkin`은 임시값입니다. Play 스토어 출시 전에는 최종 패키지 ID를 확정하고 릴리스 키, Gradle AAB, 출시 시점에 요구되는 대상 API 수준 및 실제 기기 테스트를 준비합니다.

- [Godot Android 내보내기 가이드](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html)

## 프로젝트 구성

- `scenes/select.tscn`에서 종족과 캐릭터를 고릅니다. `scripts/roster.gd`에서 캐릭터 데이터와 시작 능력치를 관리합니다.
- `scenes/world.tscn`에는 TileMapLayer 바닥, Y-sort 오브젝트, 별도 충돌, 플레이어 추적 카메라와 모바일 HUD가 있습니다.
- `scenes/player.tscn`의 이동·능력치 데이터와 `scenes/avatar.tscn`의 외형을 분리했습니다. 스프라이트 교체 규격은 [ART_SPEC.md](ART_SPEC.md)에 있습니다. 플레이어는 액션 요청과 능력치 변경 신호를 내보내므로 이후 전투와 성장 로직을 연결할 수 있습니다.

## 참고 JavaScript 구현에서 확인한 규칙

- 종족마다 캐릭터가 4명이며 기본 이동속도, 힘, 체력이 다릅니다. 최대 체력은 기본 체력에 `floor(힘 / 3)`을 더합니다. 원본은 캐릭터 변경 시 누적 성장과 현재 체력 비율을 보존합니다. 이번 빌드에는 시작 능력치를 반영하고, 픽셀 단위 이동속도에는 새 맵에 맞춰 2.6배 스케일을 적용했습니다. [캐릭터·체력 코드](https://github.com/zakael31-maker/zombie-game/blob/main/src/game/game.js#L20-L76)
- 원본의 걷기·기기·달리기 배율은 각각 1·0.45·1.7입니다. 기기 명령으로 뱀파이어는 박쥐, 늑대인간은 늑대가 됩니다. 이동하면 휴식이 해제되고, 피격 후 4초가 지나면 체력이 회복되기 시작합니다. 앉기·엎드리기·눕기는 회복을 가속합니다. [이동·회복 코드](https://github.com/zakael31-maker/zombie-game/blob/main/src/game/game.js#L150-L221)
- 근처의 먹을 수 있는 대상에게 기운이 남아 있으면 먹기와 물기 입력이 공격으로 처리됩니다. 대상이 기절하거나 체력이 떨어지면 먹어서 속도와 힘을 올리거나 물어서 동료로 만들 수 있습니다. 먹을 때 속도는 기본 1에 대상 보너스를 더하며 최대 140입니다. 특정 계열을 반복해서 먹으면 외형 특성이 생깁니다. [대상 선택](https://github.com/zakael31-maker/zombie-game/blob/main/src/game/game.js#L237-L267) · [성장·감염](https://github.com/zakael31-maker/zombie-game/blob/main/src/game/game.js#L398-L441)
- 동료 상한은 `2 + floor(힘 / 4)`입니다. 동료는 플레이어 뒤쪽에서 각자 자리를 잡고, 너무 멀어지면 따라잡도록 위치가 보정됩니다. 원본에는 동료의 전투 지원과 먹잇감 데려오기 명령도 있습니다. [동료 상한](https://github.com/zakael31-maker/zombie-game/blob/main/src/game/game.js#L137-L138) · [동료 행동](https://github.com/zakael31-maker/zombie-game/blob/main/src/game/creatures.js#L717-L750)
- 원본은 초원·겨울·사막·밀림·바닷가를 청크 단위로 관리합니다. 5초마다 위치, 캐릭터, 체력, 성장, 동료 종류, 탐험 기록 등을 버전과 함께 브라우저 `localStorage`에 자동 저장합니다. [지역 정의](https://github.com/zakael31-maker/zombie-game/blob/main/src/game/biomes.js) · [저장 코드](https://github.com/zakael31-maker/zombie-game/blob/main/src/game/game.js#L494-L509)

## 남은 작업

원본의 추가 생물과 지역, 얼음·기후 효과, 퀘스트, 고유 실내 꾸미기, 종족별 최종 변신 및 행동 애니메이션, 전투 밸런스, Android 실기기 검증 및 Google Play 출시 준비가 남아 있습니다.
