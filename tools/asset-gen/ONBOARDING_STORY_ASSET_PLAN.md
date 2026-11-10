# Kế hoạch asset cốt truyện và onboarding

Trạng thái: **Đã triển khai asset P0, `StoryIntro.tscn`, `TrainingChamber.tscn`, font và tutorial engine; cần playtest thủ công với người chơi mới**.

Mục tiêu của tài liệu này là chốt phạm vi và thông số đầu ra trước khi viết các builder three.js. Bộ asset phải giúp người chơi mới hiểu nhanh bối cảnh của `Exiled Force`, sau đó học các cơ chế đang có trong code: di chuyển, Dash, ngắm, bắn, băng đạn, ricochet và Bomb phá BreakWall.

Nguồn thiết kế:

- `docs/gdd/GDD_vi.pdf`, mục 2: cốt truyện, nhân vật và thế giới.
- `docs/gdd/GDD_vi.pdf`, mục 7.3.1: ba giai đoạn của Training Chamber.
- `docs/gdd/GDD_vi.pdf`, mục 7.4: lời thoại vô tuyến của Handler Vane.
- `docs/GAME_SPEC.md`: kích thước, màu sắc và thông số gameplay đã chốt.

## 1. Nguyên tắc phạm vi

### 1.1 Phần sẽ render thành PNG

1. Năm tranh mở đầu dạng low-poly kể câu chuyện trước khi vào Training Chamber.
2. Các biểu cảm/trạng thái truyền tin của Handler Vane.
3. Vật thể huấn luyện xuất hiện trong đấu trường: checkpoint, vùng điện, bia tập, cửa chớp, tháp pháo huấn luyện và cổng thoát.
4. Biểu tượng thiết bị đầu vào không chứa chữ: keycap trống, spacebar trống và chuột với trạng thái nút trái/phải.

### 1.2 Phần không render thành PNG

- Không ghi lời thoại trực tiếp vào ảnh. Godot dùng `RichTextLabel` để hỗ trợ tiếng Việt, đổi ngôn ngữ và chỉnh nội dung mà không render lại.
- Không render vòng bán kính Bomb, mũi tên chỉ đường, vùng checkpoint đang hoạt động hoặc waveform radio. Các phần này thay đổi theo thời gian nên vẽ bằng `_draw()`, `Line2D`, shader hoặc `Tween` trong Godot.
- Không tạo lại PlayerTank, SolidWall, BreakWall, Bomb hoặc đạn vì asset tương ứng đã có.
- Không làm video dựng sẵn. Tranh tĩnh sẽ được Godot pan/zoom nhẹ và chuyển cảnh bằng fade, giúp nhẹ hơn và dễ thay lời thoại.

## 2. Trải nghiệm người chơi mới

Luồng dự kiến:

```text
New Game
└── StoryIntro (15–25 giây, có thể Skip)
    ├── 01 Lời hứa của Valestia
    ├── 02 Vượt qua Aegis Wall
    ├── 03 Danh tính bị xóa bỏ
    ├── 04 Bị thả xuống Sector Zero
    └── 05 Mệnh lệnh của Handler Vane
        └── TrainingChamber
            ├── Giai đoạn A: Di chuyển và Dash
            ├── Giai đoạn B: Bắn và Ricochet
            └── Giai đoạn C: Bomb và BreakWall
```

Tranh mở đầu chỉ đưa ra lượng thông tin tối thiểu để người chơi hiểu ba điều:

1. Nhân vật đã tình nguyện vì gia đình sau khi tin vào chương trình “Xóa nghèo”.
2. Chương trình là lời nói dối; nhân vật bị đưa vào M-4 Scrapper và không còn đường lui.
3. Handler Vane xem người chơi như một “tài sản lao động” có thể thay thế, còn Iron Swarm là mối đe dọa trước mắt.

## 3. Danh sách asset kể chuyện

Tất cả tranh kể chuyện là file riêng, không ghép thành một spritesheet lớn. Điều này giảm bộ nhớ khi render và cho phép Godot chỉ nạp tranh đang hiển thị.

Quy ước chung:

- Kích thước PNG: `2560x1440`.
- Kích thước hiển thị logic: `640x360` — đúng tỉ lệ viewport game và quy ước lấy mẫu dư 4×.
- Đích cài đặt: `assets/sprites/story/`.
- Camera: cinematic/isometric, không dùng camera top-down hiện tại.
- Không chứa chữ trong ảnh.
- Mỗi ảnh dành một vùng ít chi tiết để đặt phụ đề bằng Godot.

| ID | File đầu ra | `kind` / `variant` | Nội dung chính | Vùng đặt chữ | Ưu tiên |
|---|---|---|---|---|---|
| ST-01 | `story_01_prosperity_recruitment.png` | `story-panel / recruitment` | Quầy tuyển mộ sáng bóng của Valestia, biểu tượng phúc lợi, một gia đình nghèo ở tiền cảnh và Aegis Wall ở xa | 35% bên trái, nền sáng ít chi tiết | P0 |
| ST-02 | `story_02_aegis_crossing.png` | `story-panel / crossing` | Đoàn tàu vận chuyển đi xuyên cổng Aegis Wall; phía trong tươi sáng, phía ngoài chuyển sang kim loại lạnh và Scorchzone | Dải dưới 25% | P0 |
| ST-03 | `story_03_scrapper_assignment.png` | `story-panel / assignment` | Thẻ dân sự bị bỏ lại, mã số vô danh và M-4 Scrapper trong khoang bảo trì công nghiệp | 35% bên phải | P0 |
| ST-04 | `story_04_sector_zero_drop.png` | `story-panel / drop` | M-4 Scrapper đang được hạ xuống đấu trường Sector Zero; bóng Iron Swarm và Colossal Fortress ở xa | Dải trên 22% | P0 |
| ST-05 | `story_05_handler_order.png` | `story-panel / handler-order` | Handler Vane trong phòng điều khiển an toàn sau Aegis Wall, nhiều màn hình theo dõi xe người chơi | 42% bên trái hoặc panel dưới | P0 |

### 3.1 Bố cục ST-01 — Lời hứa của Valestia

- Tiền cảnh: hai silhouette dân thường, túi hành lý nhỏ, quần áo màu trung tính.
- Trung cảnh: bàn tuyển mộ trắng-vàng, phù hiệu Valestia không chứa chữ, phong bì trợ cấp.
- Hậu cảnh: thành phố sạch và Aegis Wall sáng dưới nắng.
- Màu chủ đạo: `panelLight`, `accent`, `floor`, `solidWallLight`.
- Dấu hiệu bất an: bóng của hàng rào/cổng phủ lên nhân vật, nhưng chưa dùng đỏ cảnh báo.
- Phụ đề dự kiến trong Godot: “Valestia hứa một công việc tái thiết và khoản trợ cấp đủ để cứu gia đình bạn.”

### 3.2 Bố cục ST-02 — Vượt qua Aegis Wall

- Khung hình chia tự nhiên bởi cánh cổng khổng lồ.
- Bên trong tường: sáng, sạch, cờ hiệu vàng.
- Bên ngoài tường: xám xanh, khói xa và công sự quân sự.
- Xe vận chuyển đi từ vùng sáng sang vùng lạnh để thể hiện điểm không thể quay lại.
- Phụ đề dự kiến: “Khi đoàn tàu vượt Aegis Wall, lời hứa dân sự kết thúc.”

### 3.3 Bố cục ST-03 — Danh tính bị xóa bỏ

- Không mô tả bạo lực trực tiếp.
- Một thẻ nhận dạng dân sự nằm trên bàn kim loại; cạnh đó là thẻ số vô danh và mũ lái xe.
- M-4 Scrapper xanh lá nằm trong khung bảo trì, lớp giáp mỏng và các tấm vá nhìn rõ.
- Cánh tay máy/đèn kiểm tra hướng sự chú ý vào xe.
- Phụ đề dự kiến: “Tên của bạn bị thay bằng một mã số. Công việc mới là sống sót trong chiếc M-4 Scrapper.”

### 3.4 Bố cục ST-04 — Sector Zero

- Camera chéo từ trên cao, nhìn thấy đấu trường kín 640:360 như một hộp chiến đấu.
- M-4 Scrapper được hạ bằng cáp hoặc khoang thả; không cần tạo drop pod gameplay riêng.
- Silhouette Iron Swarm ở các lối vào; Colossal Fortress chỉ là khối đỏ lớn rất xa, không chiếm trọng tâm.
- Màu chuyển sang `metalDark`, `solidWall`, đỏ cảnh báo và cam cháy.
- Phụ đề dự kiến: “Sector Zero không phải công trường. Đây là một đấu trường không có đường lui.”

### 3.5 Bố cục ST-05 — Handler Vane

- Dùng lại hình dạng khuôn mặt, mũ và tai nghe từ `buildHandlerPortrait()` để nhân vật nhất quán.
- Mở rộng thành nửa người trong phòng điều khiển, phía sau là các màn hình chứa sơ đồ Arena và chỉ số “Asset 01” nhưng không bake chữ.
- Vane ở vùng bên phải; vùng bên trái dành cho dialogue panel.
- Ánh sáng phòng điều khiển lạnh, an toàn, tương phản với Sector Zero.
- Lời thoại dự kiến: “Tân binh, chào mừng đến với Project Prosperity. Hoàn thành hiệu chỉnh, nếu không gia đình cậu sẽ chẳng nhận được gì.”

## 4. Asset Handler Vane và Comms

| ID | File đầu ra | Kích thước | Frames | Nội dung | Ưu tiên |
|---|---|---:|---:|---|---|
| UI-01 | `handler_vane_4f.png` | `1024x256` | 4 × `256x256` | neutral, command, warning, signal-lost | P0 |
| UI-02 | `input_mouse_3f.png` | `384x128` | 3 × `128x128` | mouse neutral, LMB sáng, RMB sáng | P0 |
| UI-03 | `input_keycap.png` | `64x64` | 1 | Keycap trống để Godot đặt chữ W/A/S/D lên trên | P0 |
| UI-04 | `input_spacebar.png` | `192x64` | 1 | Spacebar trống, Godot đặt tên action động | P0 |

Quy tắc Handler:

- `neutral`: miệng thẳng, mắt hẹp như portrait hiện tại.
- `command`: chân mày hạ, microphone sáng đỏ.
- `warning`: ánh đỏ phản chiếu, một màn hình cảnh báo phía sau.
- `signal-lost`: cùng silhouette nhưng có ba dải glitch; chỉ dùng khi mất liên lạc hoặc chuyển cảnh.
- Không render waveform âm thanh. `TutorialHUD` sẽ tạo waveform động từ các thanh `ColorRect` hoặc `_draw()`.

Quy tắc input prompt:

- Keycap và spacebar không chứa chữ để sau này hỗ trợ remap và controller.
- Godot lấy tên phím từ `InputMap`, đặt bằng `Label` lên asset nền.
- Mouse dùng frame riêng vì vùng nút trái/phải cần highlight rõ ở kích thước nhỏ.

## 5. Danh sách asset Training Chamber

Đích cài đặt: `assets/sprites/tutorial/`.

| ID | File đầu ra | Kích thước sheet | Frames | Hiển thị logic | Builder / variant | Mục đích |
|---|---|---:|---:|---:|---|---|
| TR-01 | `checkpoint_beacon_4f.png` | `512x128` | 4 × `128x128` | `32x32` | `tutorial-prop / checkpoint` | Checkpoint Alpha/Beta/Gamma, pulse bằng frame |
| TR-02 | `shock_floor_4f.png` | `320x80` | 4 × `80x80` | `20x20` mỗi tile | `tutorial-tile / shock` | Ghép thành vùng điện bắt buộc Dash qua |
| TR-03 | `training_target_2f.png` | `256x128` | 2 × `128x128` | `32x32` | `tutorial-prop / target` | Frame idle và hit/destroyed |
| TR-04 | `blast_shutter_3f.png` | `240x160` | 3 × `80x160` | `20x40` | `tutorial-prop / shutter` | closed, moving, open khi reset arena |
| TR-05 | `training_turret_2f.png` | `256x128` | 2 × `128x128` | `32x32` | `tutorial-prop / turret` | inactive và armed; mục tiêu 1 HP ở pha Bomb |
| TR-06 | `exit_gate_3f.png` | `480x160` | 3 × `160x160` | `40x40` | `tutorial-prop / exit-gate` | locked, unlocking, open sau pha C |

### 5.1 Yêu cầu nhận diện

- Checkpoint: xanh cyan/trắng, không dùng màu đỏ của đạn địch; hình lục giác hoặc ba vòng đồng tâm để khác Bomb.
- Shock floor: vàng cảnh báo + tia điện cyan; phần nền vẫn đủ sáng để nhìn thấy xe và đạn.
- Training target: silhouette xe giả màu xám, tâm bia đỏ-trắng; không giống bất kỳ loại Iron Swarm nào.
- Blast shutter: thép xám xanh, sọc cảnh báo vàng; phải ghép được nhiều tile theo chiều dọc.
- Training turret: màu xám với đèn amber; không dùng đúng bảng màu của Guncarrier để tránh hiểu nhầm là địch thật.
- Exit gate: trắng-xanh khi mở, navy khi khóa; vùng giữa trong suốt ở frame open.

## 6. Scene tree Training Chamber dự kiến

Scene tree ban đầu được mở rộng để tách gameplay, tutorial state và UI:

```text
TrainingChamber (Node2D)
├── Floor (TileMapLayer hoặc Node2D)
├── ArenaGeometry (Node2D)
│   ├── BoundaryWalls
│   ├── SolidWalls
│   ├── BreakWalls
│   ├── BlastShutters
│   └── ExitGate
├── TutorialActors (Node2D)
│   ├── Checkpoints
│   │   ├── CheckpointAlpha (Area2D)
│   │   ├── CheckpointBeta (Area2D)
│   │   └── CheckpointGamma (Area2D)
│   ├── ShockZone (Area2D)
│   ├── TrainingTargets
│   └── TrainingTurrets
├── BombLayer (Node2D, group: bomb_layer)
├── ProjectileLayer (Node2D, group: projectile_layer)
├── EffectLayer (Node2D, group: effect_layer)
├── PlayerTank
├── TutorialDirector (Node)
├── ArenaResetController (Node)
└── HUDLayer (CanvasLayer)
    ├── GameplayHUD
    │   ├── AmmoHUD
    │   ├── BombHUD
    │   └── DashStaminaHUD
    └── TutorialHUD
        ├── CommsPanel
        │   ├── HandlerPortrait
        │   ├── SpeakerName
        │   ├── DialogueText
        │   └── Waveform
        ├── ObjectivePanel
        │   ├── ObjectiveText
        │   ├── InputPrompt
        │   └── ProgressText
        └── SkipButton
```

`TutorialDirector` điều khiển trạng thái; asset chỉ cung cấp hình ảnh. Không đặt logic hoàn thành tutorial vào sprite hoặc animation.

## 7. Mapping asset theo từng giai đoạn tutorial

### Giai đoạn A — Movement & Dash

1. Hiện Handler frame `command` và keycap W/A/S/D.
2. Kích hoạt lần lượt `checkpoint_beacon_4f` tại Alpha `(200,100)`, Beta `(440,260)`, Gamma `(540,180)`.
3. Ghép các tile `shock_floor_4f` thành vùng điện trước Gamma.
4. Hiện `input_spacebar.png` khi người chơi đến gần vùng điện.
5. Chỉ hoàn thành khi xe thực sự đi qua ShockZone trong lúc `DashComponent.is_invulnerable()`.

### Giai đoạn B — Aim, Fire & Ricochet

1. Đóng/mở `blast_shutter_3f` trong quá trình reset 1 giây.
2. Đặt hai SolidWall hiện có và hai `training_target_2f` phía sau.
3. Hiện mouse neutral để hướng dẫn aim, sau đó frame LMB để bắn.
4. Bia chỉ chuyển sang frame hit khi nhận projectile sau ít nhất một ricochet.
5. AmmoHUD hiện có chịu trách nhiệm giải thích băng 4 viên và reload; không cần asset tutorial riêng cho đạn.

### Giai đoạn C — Bomb & BreakWall

1. Reset arena bằng blast shutter.
2. Tạo cột BreakWall từ `y=80` đến `y=280` bằng asset hiện có.
3. Hiện mouse frame RMB và hai icon Bomb hiện có.
4. Đặt hai `training_turret_2f` phía bên kia rào chắn.
5. Khi Bomb nổ, BreakWall biến mất và turret chuyển frame destroyed hoặc dùng `explosion_small_6f`.
6. Mở `exit_gate_3f`, Handler chuyển về neutral, hoàn thành tutorial với 3 sao.

## 8. Kế hoạch thay đổi pipeline JavaScript

### 8.1 File mới

```text
tools/asset-gen/src/models/story.js
tools/asset-gen/src/models/tutorial.js
```

Trách nhiệm:

- `story.js`: `buildStoryPanel(THREE, opts)` với năm `variant`.
- `tutorial.js`: `buildTutorialProp(THREE, opts)` và `buildTutorialTile(THREE, opts)`.
- `ui.js`: mở rộng `buildHandlerPortrait()` để nhận `variant` và thêm builder input prompt.

Không tạo một file JavaScript cho mỗi PNG; dùng builder + `variant` để chia sẻ hình học và bảng màu.

### 8.2 Thay đổi `page.html`

Thêm builder:

```js
'story-panel': buildStoryPanel,
'tutorial-prop': buildTutorialProp,
'tutorial-tile': buildTutorialTile,
'input-prompt': buildInputPrompt,
```

Mở rộng `renderSheet()` với các tùy chọn:

```js
{
  cameraMode: 'topdown' | 'cinematic',
  cameraPosition: [x, y, z],
  cameraLookAt: [x, y, z],
  clearColor: 0xRRGGBB,
  transparent: true | false
}
```

Yêu cầu tương thích ngược:

- Job cũ không truyền `cameraMode` phải render giống hệt hiện tại.
- `topdown` tiếp tục dùng OrthographicCamera hiện tại.
- `cinematic` dùng PerspectiveCamera FOV khoảng `28–35°` hoặc OrthographicCamera isometric; chọn một loại sau khi render proof ST-01.
- Story panel dùng background opaque; sprite gameplay/tutorial tiếp tục nền trong suốt.
- Truyền cả `halfW` và `halfH` cho builder, không chỉ `half`.

### 8.3 Thay đổi `render.mjs`

Thêm hai nhóm job:

```js
story: [
  { kind: 'story-panel', variant: 'recruitment', file: 'story_01_prosperity_recruitment.png', dest: 'story', frame: 2560, frameH: 1440, count: 1, cameraMode: 'cinematic', transparent: false },
  { kind: 'story-panel', variant: 'crossing', file: 'story_02_aegis_crossing.png', dest: 'story', frame: 2560, frameH: 1440, count: 1, cameraMode: 'cinematic', transparent: false },
  { kind: 'story-panel', variant: 'assignment', file: 'story_03_scrapper_assignment.png', dest: 'story', frame: 2560, frameH: 1440, count: 1, cameraMode: 'cinematic', transparent: false },
  { kind: 'story-panel', variant: 'drop', file: 'story_04_sector_zero_drop.png', dest: 'story', frame: 2560, frameH: 1440, count: 1, cameraMode: 'cinematic', transparent: false },
  { kind: 'story-panel', variant: 'handler-order', file: 'story_05_handler_order.png', dest: 'story', frame: 2560, frameH: 1440, count: 1, cameraMode: 'cinematic', transparent: false },
],
tutorial: [
  // Các job TR-01 đến TR-06 và UI-02 đến UI-04 theo bảng phía trên.
],
```

`JOBS.all` tiếp tục tự động chứa hai nhóm mới.

### 8.4 Thay đổi `package.json`

```json
"render:story": "node src/render.mjs story",
"render:tutorial": "node src/render.mjs tutorial",
"install:story": "node src/render.mjs story --install",
"install:tutorial": "node src/render.mjs tutorial --install"
```

## 9. Bổ sung bảng màu

Chỉ bổ sung màu khi các màu hiện tại không đủ. Dự kiến:

```js
propagandaBlue: 0x79aee8,
propagandaGold: 0xffd86b,
sectorDust: 0xb9aa91,
sectorSky: 0x8996a8,
hazardCyan: 0x36d9e8,
hazardAmber: 0xffb020,
warningRed: 0xe5173f,
screenGlow: 0x9ee7ff,
```

Không đổi màu gameplay đã chốt. `warningRed` có thể alias `enemyShell` thay vì tạo giá trị trùng.

## 10. Thứ tự triển khai

### Bước 1 — Proof kỹ thuật

1. Mở rộng renderer cho camera cinematic và background opaque.
2. Viết `story.js` chỉ với ST-01.
3. Render ST-01 ở `2560x1440`.
4. Kiểm tra bố cục khi scale xuống `640x360`, `1280x720` và `1920x1080`.
5. Chốt camera trước khi dựng bốn tranh còn lại.

### Bước 2 — Bộ story P0

1. Hoàn thiện ST-02 đến ST-05.
2. Render từng ảnh riêng.
3. Ghép preview có text overlay giả lập để kiểm tra safe area, nhưng không ghi text vào PNG chính.
4. Cài vào `assets/sprites/story/`.

### Bước 3 — Handler và input prompt

1. Refactor `buildHandlerPortrait()` nhận variant mà không đổi byte/diện mạo frame neutral hiện có nếu có thể.
2. Render `handler_vane_4f.png`.
3. Render keycap, spacebar và mouse sheet.

### Bước 4 — Props Training Chamber

1. Checkpoint và shock floor.
2. Training target và turret.
3. Blast shutter và exit gate.
4. Render preview đặt trên `floor_panel.png` ở scale logic thật.

### Bước 5 — Godot integration

1. `StoryIntro.tscn`: TextureRect + RichTextLabel + Tween + Skip.
2. `TrainingChamber.tscn` theo scene tree ở mục 6.
3. `TutorialDirector.gd`: state machine ba phase.
4. Thêm signal gameplay: `fired`, `reload_started`, `dash_started`, `ricocheted`, `bomb_deployed`, `destroyed`.
5. Lưu `tutorial_completed` sau khi hoàn thành; vẫn cho phép chơi lại.

## 11. Tiêu chí nghiệm thu asset

### Tự động

- Mọi file nạp được bằng Godot 4.3.
- Kích thước và số frame khớp bảng inventory.
- PNG story có nền opaque; PNG props/UI có alpha.
- Không có text bake trong PNG.
- Job cũ vẫn render và test hiện tại không bị thay đổi.
- Tổng dung lượng năm story panel mục tiêu không quá khoảng `15 MB`; nếu vượt, tối ưu hình học/màu trước khi giảm độ phân giải.

### Kiểm tra bằng mắt

- Xem mỗi story card ở kích thước logic `640x360`, không chỉ ảnh gốc 2560x1440.
- Người chưa đọc GDD có thể mô tả đúng: lời tuyển mộ là giả dối, người chơi bị đưa vào xe tăng, Sector Zero là đấu trường.
- Safe area đủ sạch để phụ đề hai dòng đọc rõ.
- Checkpoint, hazard, target và turret phân biệt được trong dưới 1 giây.
- Input prompt đọc được ở cửa sổ Full HD sau khi game scale 3×.

### Playtest onboarding

- Người chơi mới hoàn thành ba phase mà không được giải thích miệng.
- Tutorial không chuyển bước chỉ vì người chơi nhấn đúng phím; phải xác nhận kết quả gameplay.
- Có thể bỏ qua story và tutorial, nhưng có thể mở lại từ menu.
- Thời lượng mục tiêu: story 15–25 giây nếu không skip; Training Chamber 60–120 giây.

## 12. Definition of Done

Bộ asset onboarding được xem là hoàn thành khi:

1. Toàn bộ asset P0 đã render, cài vào `assets/sprites/story`, `assets/sprites/tutorial` và `assets/sprites/ui`.
2. Có preview sheet hoặc scene preview cho từng nhóm.
3. Godot import không có lỗi và test kích thước asset đạt.
4. StoryIntro hiển thị đủ năm tranh với text tách rời.
5. Training Chamber dùng đúng asset ở cả ba phase.
6. Một người chưa biết game có thể hiểu premise và hoàn thành tutorial mà không cần hướng dẫn trực tiếp từ thành viên nhóm.
