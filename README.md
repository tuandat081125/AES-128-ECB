# AES-128 ECB IP Core (Vivado + MicroBlaze/Vitis)

Lõi mã hóa/giải mã **AES-128 (chế độ ECB)** viết bằng SystemVerilog, đóng gói thành IP có giao diện **AXI4-Lite slave**. Dự án gồm:

- **RTL** của lõi AES-128 (mã hóa + giải mã, tự mở rộng khóa).
- **Wrapper AXI4-Lite** (`aes128_ip`) để gắn vào Block Design.
- **Testbench SystemVerilog** (kiểu UVM-lite: generator, driver, monitor, scoreboard) và testbench dùng **AXI VIP**.
- **Ứng dụng Vitis (C)** chạy trên MicroBlaze, điều khiển IP qua AXI4-Lite, đo số chu kỳ bằng AXI Timer và in kết quả kiểm tra vector chuẩn FIPS-197 qua UART.

> Công cụ: Vivado / Vitis **2025.2**. Part mục tiêu: **xc7a35ticsg324-1L** (Artix-7). Board: **Arty A7-35T**. Clock hệ thống: **100 MHz**.

---

## Tính năng

- AES-128, khối 128 bit, khóa 128 bit, chế độ ECB.
- Mã hóa và giải mã chọn bằng bit `inv`.
- Mở rộng khóa (Key Expansion) tích hợp sẵn, thực hiện lại ở mỗi lần `start`.
- Datapath lặp theo vòng (round-iterative): tái sử dụng phần cứng qua các vòng, điều khiển bằng FSM.
- Handshake `start` / `busy` / `data_out_ready`.
- Giao diện AXI4-Lite 32 bit, phần mềm thăm dò cờ `done` trong thanh ghi `STATUS`.

---

## Cấu trúc thư mục

Chỉ liệt kê các thư mục/tệp quan trọng (đã bỏ qua file sinh tự động của Vivado/Vitis).

```
.
├── AES-128.srcs/
│   ├── sources_1/
│   │   ├── new/                      # RTL
│   │   │   ├── aes128.sv             # Lõi AES-128 (datapath + FSM)
│   │   │   ├── aes128_axi_slave.sv   # AXI4-Lite slave + thanh ghi điều khiển và trạng thái
│   │   │   ├── aes128_ip.v           # Top wrapper của IP (đóng gói IP)
│   │   │   ├── sbox.sv / inv_sbox.sv         # S-box / Inverse S-box (ROM)
│   │   │   ├── sub_bytes.sv / inv_sub_bytes.sv
│   │   │   ├── shift_rows.sv / inv_shift_rows.sv
│   │   │   ├── mix_columns.sv / inv_mix_columns.sv
│   │   │   ├── add_round_key.sv
│   │   │   ├── rot_word.sv           # RotWord cho Key Expansion
│   │   │   └── add_rcon.sv           # Cộng Rcon cho Key Expansion
│   │   └── bd/
│   │       ├── platform_design/      # BD hệ thống: MicroBlaze + AES IP + UARTLite + Timer + INTC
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
│       ├── app.c                     # Main: kiểm tra AES, đo chu kỳ và in kết quả qua UART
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
| `rst` | in | Reset đồng bộ, **tích cực mức thấp** |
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
   - Giải mã dùng đường nghịch đảo (InvShiftRows → InvSubBytes → AddRoundKey → InvMixColumns) với round key lấy theo thứ tự ngược. Vòng cuối bỏ InvMixColumns.

### Wrapper `aes128_axi_slave` / `aes128_ip`

- AXI4-Lite 32 bit, `C_S00_AXI_ADDR_WIDTH = 6` (vùng địa chỉ 64 byte).
- Mỗi giao dịch ghi/đọc trả `OKAY` (`resp = 2'b00`).
- Khi `busy = 1`, ghi vào KEY/DATA_IN và bit `start`/`inv` bị bỏ qua.

---

## Bản đồ thanh ghi

Offset tính theo byte so với địa chỉ cơ sở của IP.

| Offset | Tên | Quyền | Mô tả |
|---|---|---|---|
| `0x00` | `CTRL` | RW | `[0]` start (dạng xung) · `[1]` inv (0: mã hóa, 1: giải mã) · `[31:2]` dự phòng |
| `0x04` | `STATUS` | RO | `[0]` done · `[1]` busy |
| `0x10 – 0x1C` | `KEY` | WO | Khóa 128 bit. `0x10` = bit `[127:96]`, `0x1C` = bit `[31:0]` |
| `0x20 – 0x2C` | `DATA_IN` | RW | Dữ liệu vào. `0x20` = bit `[127:96]` |
| `0x30 – 0x3C` | `DATA_OUT` | RO | Dữ liệu ra. `0x30` = bit `[127:96]` |

Ghi `CTRL = 0x1` để mã hóa hoặc `CTRL = 0x3` để giải mã. Phần mềm đọc `STATUS` đến khi `done = 1` hoặc hết số lần chờ cho phép. Khi hoàn thành, đọc bốn từ `DATA_OUT`.

### Địa chỉ cơ sở

| Môi trường | Base address |
|---|---|
| `verification_design` (AXI VIP) | `0xC0000000` |
| `platform_design` (MicroBlaze) | Theo **Address Editor** của `platform_design` và cấu hình phần cứng xuất sang Vitis |

---

## Hệ thống nhúng (`platform_design`)

Block Design gồm: MicroBlaze + LMB BRAM (local memory), MDM (debug), `aes128_ip`, AXI UARTLite, AXI Timer, AXI Interrupt Controller, AXI SmartConnect, Processor System Reset và Clocking Wizard (100 MHz).

| Ngoại vi | Cơ chế xử lý |
|---|---|
| AXI UARTLite | Kết nối ngắt tới INTC, truyền kết quả qua UART |
| AXI Timer | Kết nối ngắt tới INTC, đo số chu kỳ |
| AES IP | Không có chân ngắt, MicroBlaze thăm dò `STATUS.done` |

---

## Ứng dụng Vitis

Luồng chạy của `app.c`:

1. Khởi tạo hệ thống và các ngoại vi phục vụ kiểm thử.
2. Nạp khóa bằng `aes128_set_key`.
3. Gọi `aes128_encrypt` rồi `aes128_decrypt` với vector **FIPS-197 Appendix C.1**:
   - Key: `000102030405060708090a0b0c0d0e0f`
   - Plaintext: `00112233445566778899aabbccddeeff`
   - Ciphertext: `69c4e0d86a7b0430d8cdb78070b4c55a`
4. Đo số chu kỳ bằng AXI Timer, đối chiếu kết quả và in `PASS` / `FAIL` qua UART.

Driver (`aes128.h/.c`) điều khiển IP qua các thanh ghi `KEY`, `DATA_IN`, `CTRL`, `STATUS` và `DATA_OUT`.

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
| `tb_aes128` | So sánh `data_out` với mô hình tham chiếu và từng bước nội bộ với FIPS-197 | 16 giao dịch và 104 phép kiểm tra nội bộ đều đạt |
| `aes128_vip_sim` | Kiểm tra qua AXI4-Lite (ghi key/data, start, đọc `STATUS.done`, đọc kết quả, giải mã lại) | 2 phép thử đạt, 0 lỗi |

`tb_aes128` dùng `bind` để gắn `aes_probe_if` vào lõi `aes128`, giúp theo dõi tín hiệu nội bộ từng vòng mà không sửa RTL. Testbench AXI VIP có watchdog 100 µs.

### 3. Chạy trên phần cứng

1. Chọn top `platform_design_wrapper`, chạy Synthesis → Implementation → Generate Bitstream.
2. **File → Export → Export Hardware** (kèm bitstream) để có XSA.
3. Mở Vitis, dùng workspace `Vitis/`, build platform và application.
4. Mở terminal UART theo cấu hình AXI UARTLite, nạp bitstream và chạy tệp ELF trên MicroBlaze.

Giá trị mong đợi trên UART:

```
Mã hóa:  69c4e0d86a7b0430d8cdb78070b4c55a
PASS
Giải mã: 00112233445566778899aabbccddeeff
PASS
```

---

## Ví dụ lập trình nhanh

Ví dụ truy cập trực tiếp thanh ghi với `base` là địa chỉ IP trong hệ thống MicroBlaze.

```c
#include "xil_io.h"

int aes_example(UINTPTR base, u32 ct[4], u32 max_polls)
{
    const u32 key[4] = {0x00010203, 0x04050607, 0x08090a0b, 0x0c0d0e0f};
    const u32 pt[4]  = {0x00112233, 0x44556677, 0x8899aabb, 0xccddeeff};

    if (!max_polls || (Xil_In32(base + 0x04) & 2U)) return -1;
    for (int i = 0; i < 4; ++i) {
        Xil_Out32(base + 0x10 + 4*i, key[i]);
        Xil_Out32(base + 0x20 + 4*i, pt[i]);
    }
    Xil_Out32(base, 0x1U);
    while (max_polls--) {
        if (Xil_In32(base + 0x04) & 1U) {
            for (int i = 0; i < 4; ++i)
                ct[i] = Xil_In32(base + 0x30 + 4*i);
            return 0;
        }
    }
    return -2;  // Hết số lần chờ
}
```

Giải mã: nạp bản mã vào `DATA_IN` và ghi `CTRL = 0x3`.

---

## Tài liệu tham khảo

- FIPS-197: *Advanced Encryption Standard (AES)*.
- Xilinx/AMD: AXI4-Lite, AXI VIP, MicroBlaze, AXI UARTLite, AXI Timer, AXI INTC.
