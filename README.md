# AES-128 ECB IP Core (Vivado + MicroBlaze/Vitis)

Lõi mã hóa/giải mã **AES-128 (chế độ ECB)** viết bằng SystemVerilog, đóng gói thành IP có giao diện **AXI4-Lite slave** kèm ngắt. Dự án gồm:

- **RTL** của lõi AES-128 (mã hóa + giải mã, tự mở rộng khóa).
- **Wrapper AXI4-Lite** (`aes128_ip`) để gắn vào Block Design.
- **Testbench SystemVerilog** (kiểu UVM-lite: generator, driver, monitor, scoreboard) và testbench dùng **AXI VIP**.
- **Ứng dụng Vitis (C)** chạy trên MicroBlaze, điều khiển IP qua UART + ngắt và kiểm tra bằng vector chuẩn FIPS-197.

> Công cụ: Vivado / Vitis **2025.2**. Part mục tiêu: **xc7a100tcsg324-1** (Artix-7) (Board Arty A7-35). Clock hệ thống: **100 MHz**.

---

## Tính năng

- AES-128, khối 128 bit, khóa 128 bit, chế độ ECB.
- Mã hóa và giải mã chọn bằng bit `inv`.
- Mở rộng khóa (Key Expansion) tích hợp sẵn, thực hiện lại ở mỗi lần `start`.
- Datapath lặp theo vòng (round-iterative): dùng chung một bộ SubBytes/ShiftRows/MixColumns cho cả 10 vòng, điều khiển bằng FSM.
- Handshake `start` / `busy` / `data_out_ready`.
- Giao diện AXI4-Lite 32 bit, có ngắt `interrupt` (bật/tắt và xóa bằng thanh ghi).

---

## Cấu trúc thư mục

Chỉ liệt kê các thư mục/tệp quan trọng (đã bỏ qua file sinh tự động của Vivado/Vitis).

```
.
├── AES-128.srcs/
│   ├── sources_1/
│   │   ├── new/                      # RTL
│   │   │   ├── aes128.sv             # Lõi AES-128 (datapath + FSM)
│   │   │   ├── aes128_axi_slave.sv   # AXI4-Lite slave + thanh ghi + ngắt
│   │   │   ├── aes128_ip.v           # Top wrapper của IP (đóng gói IP)
│   │   │   ├── sbox.sv / inv_sbox.sv         # S-box / Inverse S-box (ROM)
│   │   │   ├── sub_bytes.sv / inv_sub_bytes.sv
│   │   │   ├── shift_rows.sv / inv_shift_rows.sv
│   │   │   ├── mix_columns.sv / inv_mix_columns.sv
│   │   │   ├── add_round_key.sv
│   │   │   ├── rot_word.sv           # RotWord cho Key Expansion
│   │   │   └── add_rcon.sv           # Cộng Rcon cho Key Expansion
│   │   └── bd/
│   │       ├── platform_design/      # BD hệ thống: MicroBlaze + AES IP + UARTLite + INTC
│   │       └── verification_design/  # BD mô phỏng: AXI VIP master + AES IP
│   ├── sim_1/new/                    # Testbench
│   │   ├── tb_aes128.sv              # Testbench theo lớp, so sánh cả trạng thái nội bộ từng vòng
│   │   ├── tb_aes128_raw.sv          # Testbench đơn giản (vector FIPS-197)
│   │   ├── aes128_vip_sim.sv         # Testbench AXI VIP end-to-end
│   │   ├── aes128_tb_func.sv         # (chưa dùng, module rỗng)
│   │   └── aes128_ref.c              # (chưa dùng, file rỗng)
│   └── constrs_1/new/clock_freq.xdc  # create_clock 10 ns (100 MHz)
├── Vitis/
│   ├── platform/                     # Platform xuất từ XSA (standalone, MicroBlaze)
│   └── app/src/                      # Ứng dụng C
│       ├── app.c                     # Main: UART + INTC + test AES
│       ├── aes128.c / aes128.h       # Driver mức thanh ghi cho AES IP
│       └── platform.c / platform.h
└── Backup/sources_1/                 # Bản sao lưu RTL và verification BD
```

---

## Kiến trúc

### Lõi `aes128`

| Cổng | Hướng | Mô tả |
|---|---|---|
| `clk` | in | Clock |
| `rst` | in | Reset **tích cực mức thấp** |
| `inv` | in | `0` = mã hóa, `1` = giải mã |
| `data_in[0:127]` | in | Bản rõ / bản mã đầu vào |
| `key[0:127]` | in | Khóa 128 bit |
| `data_out[0:127]` | out | Kết quả |
| `start` | in | Xung bắt đầu (1 chu kỳ) |
| `data_out_ready` | out | Kết quả đã sẵn sàng (giữ đến lần `start` kế tiếp) |
| `busy` | out | Đang xử lý |

Lưu ý: các bus dùng thứ tự bit `[0:127]` (bit 0 là MSB), khác với thanh ghi AXI dùng `[127:0]`.

Điều khiển gồm hai FSM:

1. **FSM Key Expansion**: `IDLE_KE → TEMP_KE → ROUND_KE → … → DONE_KE`. Mỗi vòng tính 4 word khóa (`woffs[0..3]`), kết quả lưu vào `key_expanded` (1408 bit = 11 round key).
2. **FSM Round**: `IDLE → KEY_EXPANSION → ROUND0 → ROUND1TO9 → ROUND10 → IDLE`.
   - `ROUND0`: AddRoundKey ban đầu.
   - `ROUND1TO9`: SubBytes → ShiftRows → MixColumns → AddRoundKey.
   - `ROUND10`: SubBytes → ShiftRows → AddRoundKey (không MixColumns).
   - Giải mã dùng đường nghịch đảo (InvShiftRows → InvSubBytes → AddRoundKey → InvMixColumns) với round key lấy theo thứ tự ngược.

### Wrapper `aes128_axi_slave` / `aes128_ip`

- AXI4-Lite 32 bit, `C_S00_AXI_ADDR_WIDTH = 6` (vùng địa chỉ 64 byte).
- Mỗi giao dịch ghi/đọc trả `OKAY` (`resp = 2'b00`).
- Khi `busy = 1`, ghi vào KEY/DATA_IN và bit `start`/`inv` bị bỏ qua.

---

## Bản đồ thanh ghi

Offset tính theo byte so với địa chỉ cơ sở của IP.

| Offset | Tên | Quyền | Mô tả |
|---|---|---|---|
| `0x00` | `CTRL` | RW | `[0]` start (tự xóa, dạng xung) · `[1]` inv (0: mã hóa, 1: giải mã) · `[2]` irq_en · `[3]` irq_rst |
| `0x04` | `STATUS` | RO | `[0]` done · `[1]` busy |
| `0x10 – 0x1C` | `KEY` | WO | Khóa 128 bit. `0x10` = bit `[127:96]`, `0x1C` = bit `[31:0]` |
| `0x20 – 0x2C` | `DATA_IN` | RW | Dữ liệu vào. `0x20` = bit `[127:96]` |
| `0x30 – 0x3C` | `DATA_OUT` | RO | Dữ liệu ra. `0x30` = bit `[127:96]` |

Ngắt:

```
interrupt = done & irq_en & ~irq_rst & ~start
```

Ghi `CTRL[3]` (irq_rst) để hạ ngắt sau khi đã xử lý.

### Địa chỉ cơ sở

| Môi trường | Base address |
|---|---|
| `verification_design` (AXI VIP) | `0xC0000000` |
| `platform_design` (MicroBlaze) | `0x44A00000` (hằng số `AES_BASE` trong `app.c`; **hãy đối chiếu với Address Editor**) |

---

## Hệ thống nhúng (`platform_design`)

Block Design gồm: MicroBlaze + LMB BRAM (local memory), MDM (debug), `aes128_ip`, AXI UARTLite, AXI Interrupt Controller, AXI Interconnect, Processor System Reset, clock 100 MHz.

Ngắt vào INTC (qua Concat):

| ID | Nguồn |
|---|---|
| 0 | UARTLite (nhận ký tự) |
| 1 | AES IP |

---

## Ứng dụng Vitis

Luồng chạy của `app.c`:

1. Khởi tạo UARTLite và INTC, đăng ký handler cho UART (ID 0) và AES (ID 1).
2. Chờ ký tự `s` từ UART (đặt cờ `start_req`).
3. Khi nhận `s`: chạy `aes_test` mã hóa rồi giải mã với vector **FIPS-197 Appendix C.1**:
   - Key: `000102030405060708090a0b0c0d0e0f`
   - Plaintext: `00112233445566778899aabbccddeeff`
   - Ciphertext: `69c4e0d86a7b0430d8cdb78070b4c55a`
4. In ra UART kết quả và `PASS` / `FAIL`.

Driver (`aes128.h/.c`): `AES_LoadKey`, `AES_LoadDIN`, `AES_ReadDOUT`, `AES_ReadSTATUS`, `AES_WriteCTRL`, `AES_SetCTRL`, `AES_ReadCTRL`.

---

## Hướng dẫn sử dụng

### 1. Mở dự án

1. Mở Vivado 2025.2, chọn **Open Project** → `AES-128.xpr`.
2. Block Design `platform_design` dùng cho phần cứng; `verification_design` dùng cho mô phỏng AXI VIP.

### 2. Mô phỏng

Trong **Simulation Sources**, chọn top module rồi **Run Behavioral Simulation**:

| Top | Mục đích | Kết quả mong đợi |
|---|---|---|
| `tb_aes128_raw` | Chạy nhanh một vector mã hóa | In `data_out` khi xong |
| `tb_aes128` | Kiểm tra theo lớp: so sánh `data_out` và từng bước nội bộ (SubBytes, ShiftRows, MixColumns, AddRoundKey, round key) với mô hình tham chiếu | Báo `PASS=… FAIL=…` của hai scoreboard |
| `aes128_vip_sim` | Kiểm tra end-to-end qua AXI4-Lite (ghi key/data, start, chờ ngắt, đọc kết quả, giải mã lại) | `Data encryption match` / `Data decryption match` |

`tb_aes128` dùng `bind` để gắn `aes_probe_if` vào lõi `aes128`, giúp theo dõi tín hiệu nội bộ từng vòng mà không sửa RTL. Testbench có watchdog thời gian.

### 3. Chạy trên phần cứng

1. Synthesis → Implementation → Generate Bitstream.
2. **File → Export → Export Hardware** (kèm bitstream) để có XSA.
3. Mở Vitis, dùng workspace `Vitis/`, build platform và application.
4. Nạp bitstream, chạy ứng dụng, mở terminal UART (baud rate theo cấu hình AXI UARTLite trong Block Design) và gửi ký tự `s`.

Kết quả mong đợi trên UART:

```
UART INIT SUCCESSFUL
INTC INIT SUCCESSFUL
INTC SELF TEST SUCCESSFUL
Cipher: 69c4e0d86a7b0430d8cdb78070b4c55a
PASS
Cipher: 00112233445566778899aabbccddeeff
PASS
```

---

## Ví dụ lập trình nhanh

```c
#include "aes128.h"

#define AES_BASE 0x44A00000

u32 key[4] = {0x00010203, 0x04050607, 0x08090a0b, 0x0c0d0e0f};
u32 pt[4]  = {0x00112233, 0x44556677, 0x8899aabb, 0xccddeeff};
u32 ct[4];

AES_LoadKey(AES_BASE, key);
AES_LoadDIN(AES_BASE, pt);
AES_WriteCTRL(AES_BASE, CTRL_START);            // mã hóa (inv = 0)
while (!(AES_ReadSTATUS(AES_BASE) & STATUS_DONE));
AES_ReadDOUT(AES_BASE, ct);                     // ct = 69c4e0d8 6a7b0430 d8cdb780 70b4c55a
```

Giải mã: thêm `CTRL_INV` vào giá trị ghi `CTRL`.

---


## Tài liệu tham khảo

- FIPS-197: *Advanced Encryption Standard (AES)*.
- Xilinx/AMD: AXI4-Lite, AXI VIP, MicroBlaze, AXI UARTLite, AXI INTC.
