# Little Nightkin

Android 가로 화면용 Godot 4 성장 RPG의 탐험·동료 육성 테스트 빌드입니다. 게임 UI는 영어이며 플레이스홀더 캐릭터와 탐험 맵은 이 프로젝트용으로 제작했습니다.

## 실행

1. Godot 4.7.2에서 `project.godot`을 가져온 뒤 **F5**로 프로젝트를 실행합니다.
2. Zombie, Vampire, Werewolf 중 종족을 고르고 캐릭터 카드 4개 중 하나를 선택합니다.
3. **Explore as …**를 눌러 탐험을 시작합니다. PC에서는 **WASD** 또는 **방향키**, 모바일에서는 왼쪽 아래 조이스틱으로 움직입니다. PC 액션 키는 **J** 공격, **K** 물기, **E** 먹기, **F** 대화, **L** 달리기, **C** 기어가기, **R** 휴식입니다. 모바일에서는 HUD 버튼을 사용합니다. Sprout에서 7가지 방향별 PNG 애니메이션을 볼 수 있습니다.
   **Zombie → Rot**와 **Vampire → Lilith**에서는 고딕풍 8방향 외형, 초상화, 대기·걷기·달리기 모션을 확인할 수 있습니다.
4. 숲길을 따라 동쪽으로 가면 **Lantern Village**와 **Briar Hills**, 남쪽 길을 따라가면 **Mosswater Marsh**와 **Moonflower Meadow**가 나옵니다. **Characters** 버튼으로 선택 화면에 돌아갈 수 있습니다.

## 탐험 테스트

- 동물은 지역에 따라 토끼·사슴·여우·개구리·멧돼지·양이 나옵니다. 마을 주민은 가까이 가서 **Talk / F**로 대화할 수 있습니다.
- 가까운 생명체에게 **Attack / J**를 사용해 어지러워졌다는 표시가 나오면 **Bite / K**로 동료로 만들거나 **Eat / E**로 능력치를 올립니다. 동료 한도는 `2 + floor(힘 / 4)`입니다. 개구리는 습지, 양은 남동쪽 초원에서 찾기 쉽습니다.
- 멧돼지와 경비원은 공격을 받으면 반격합니다. **Rest / R**로 체력을 회복할 수 있고, 쓰러지면 시작 지점에서 일어납니다. 현재 테스트 진행 상태는 실행 중에 유지됩니다.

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

종족별 변신, 생명체와 주민의 최종 스프라이트·AI, 퀘스트, 동료 명령, 생명체 및 전투 밸런스, Godot `user://` 저장과 불러오기, 최종 그래픽·애니메이션, Android 실기기 검증 및 Google Play 출시 준비가 남아 있습니다.
