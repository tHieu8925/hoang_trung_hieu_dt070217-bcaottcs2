# ĐỌC CẢM BIẾN ÁNH SÁNG BH1750 QUA I2C VÀ TỰ ĐỘNG ĐIỀU CHỈNH ĐỘ SÁNG LED TRÊN ARTY A7-35T

**Học phần:** Thực tập cơ sở 2  
**Đề tài:** I2C đọc cảm biến ánh sáng BH1750 tự chỉnh độ sáng trên Arty A7-35T  
Sinh viên thực hiện: Phạm Quang Anh — MSSV: DT070202 — Lớp: L02
Giảng viên hướng dẫn: ThS. Nguyễn Thanh Ngọc
**Nền tảng phần cứng:** Digilent Arty A7-35T (`xc7a35ticsg324-1L`)  
**Công cụ thiết kế:** Xilinx Vivado 2022.2  
**Ngôn ngữ mô tả phần cứng:** VHDL  
**Video Demo:**https://drive.google.com/drive/folders/1zpbIiBRc7CM9pGqNSfBwnjunaSXn87Go?usp=sharing

---

## 1. Giới thiệu đề tài

Đề tài xây dựng hệ thống đo cường độ ánh sáng môi trường sử dụng cảm biến **BH1750** thông qua giao tiếp **I2C** trên bo mạch FPGA **Digilent Arty A7-35T**.

Hệ thống được thiết kế bằng ngôn ngữ VHDL trên phần mềm Vivado 2022.2, sử dụng xung nhịp hệ thống 100 MHz.

FPGA thực hiện giao tiếp I2C với cảm biến BH1750 để đọc giá trị ánh sáng, sau đó xử lý dữ liệu và điều khiển độ sáng LED bằng phương pháp điều chế độ rộng xung **PWM**.

Nguyên lý hoạt động:
- Khi môi trường tối, LED tự động tăng độ sáng.
- Khi môi trường có ánh sáng trung bình, LED giảm độ sáng.
- Khi môi trường sáng mạnh, LED giảm độ sáng xuống mức thấp hơn.

Mục tiêu của đề tài là tìm hiểu giao tiếp I2C, xử lý dữ liệu cảm biến và ứng dụng PWM trong điều khiển thiết bị ngoại vi bằng FPGA.

---

## 2. Cấu trúc kho lưu trữ

| Đường dẫn | Mô tả chức năng |
| :--- | :--- |
| `Mã VHDL/top.vhd` | Module điều khiển trung tâm, kết nối các khối chức năng của hệ thống. |
| `Mã VHDL/i2c_master.vhd` | Module điều khiển giao tiếp I2C, gửi lệnh và nhận dữ liệu từ BH1750. |
| `Mã VHDL/bh1750_controller.vhd` | Điều khiển cảm biến BH1750, khởi tạo và thực hiện quá trình đọc dữ liệu ánh sáng. |
| `Mã VHDL/lux_processor.vhd` | Xử lý dữ liệu cảm biến và xác định mức độ sáng LED. |
| `Mã VHDL/pwm_controller.vhd` | Tạo tín hiệu PWM để điều chỉnh độ sáng LED. |
| `Mã VHDL/tb_top.vhd` | Testbench mô phỏng thiết kế Top Module. |
| `Mã VHDL/top.xdc` | Ràng buộc chân vật lý FPGA Arty A7-35T. |
| `Bao_cao/` | Chứa báo cáo PDF và tài liệu của đề tài. |
| `Anh_thu_nghiem/` | Chứa hình ảnh đấu nối phần cứng, mô phỏng và kết quả thử nghiệm. |
| `Video_thuc_te/` | Chứa video trình diễn hoạt động của hệ thống. |
| `.gitignore` | Bỏ qua các thư mục và tệp trung gian được tạo ra trong quá trình sử dụng Vivado. |

---

## 3. Sơ đồ kết nối phần cứng

### 3.1. Kết nối BH1750 với Arty A7-35T

| Chân BH1750 | Chân Arty A7-35T | Chức năng |
| :--- | :--- | :--- |
| VCC | 3.3V | Cấp nguồn cảm biến |
| GND | GND | Nối đất |
| SCL | JA1 (G13) | Xung clock I2C |
| SDA | JA2 (B11) | Đường truyền dữ liệu I2C |
| ADDR | GND | Chọn địa chỉ I2C 0x23 |

### 3.2. Kết nối LED

| Thành phần | Kết nối | Chức năng |
| :--- | :--- | :--- |
| JA3 | Điện trở 220Ω | Ngõ ra PWM |
| Điện trở 220Ω | Chân dài LED | Hạn chế dòng điện |
| Chân ngắn LED | GND | Nối đất |

### 3.3. Ràng buộc chân FPGA (`top.xdc`)

| Tín hiệu | Chân FPGA | Chuẩn I/O | Mô tả |
| :--- | :--- | :--- | :--- |
| `clk` | E3 | LVCMOS33 | Xung nhịp hệ thống 100 MHz |
| `rst` | D9 | LVCMOS33 | Nút nhấn reset BTN0 |
| `i2c_scl` | G13 | LVCMOS33 | Tín hiệu clock I2C |
| `i2c_sda` | B11 | LVCMOS33 | Tín hiệu dữ liệu I2C |
| `led_pwm` | A11 | LVCMOS33 | Tín hiệu PWM điều khiển LED |

---

## 4. Nguyên lý hoạt động của hệ thống

Hệ thống hoạt động theo các bước:

1. FPGA khởi tạo giao tiếp I2C và gửi lệnh khởi động cảm biến BH1750.
2. Cảm biến thực hiện quá trình đo cường độ ánh sáng.
3. FPGA đọc dữ liệu ánh sáng từ cảm biến qua giao tiếp I2C.
4. Khối xử lý dữ liệu xác định mức độ sáng dựa trên giá trị cảm biến.
5. Bộ điều khiển PWM tạo tín hiệu có độ rộng xung phù hợp.
6. LED thay đổi độ sáng tương ứng với điều kiện ánh sáng môi trường.

### Phân chia mức điều khiển PWM

| Giá trị dữ liệu cảm biến (raw) | Duty Cycle | Trạng thái LED |
| :--- | :--- | :--- |
| Nhỏ hơn 120 | 100% | Sáng tối đa |
| Từ 120 đến dưới 360 | 75% | Sáng cao |
| Từ 360 đến dưới 720 | 50% | Sáng trung bình |
| Từ 720 trở lên | 20% | Sáng thấp |

*Các ngưỡng trên là giá trị cấu hình trong thiết kế, có thể điều chỉnh trong quá trình thử nghiệm thực tế.*

---

## 5. Kết quả mô phỏng và thử nghiệm

Các nội dung cần trình bày trong phần kết quả:

- Sơ đồ khối và sơ đồ RTL của hệ thống trên Vivado.
- Dạng sóng mô phỏng các tín hiệu clock, reset, I2C và PWM.
- Hình ảnh đấu nối cảm biến BH1750 với FPGA Arty A7-35T.
- Kết quả thay đổi độ sáng LED khi thay đổi điều kiện ánh sáng môi trường.
- Video trình diễn hoạt động thực tế của hệ thống.

### Hình ảnh minh họa

**1. Sơ đồ RTL trên Vivado:**

![RTL Schematic](Anh_thu_nghiem/rtl_schematic.png)

**2. Dạng sóng mô phỏng:**

![Simulation Waveform](Anh_thu_nghiem/waveform.png)

**3. Hình ảnh đấu nối phần cứng:**

![Hardware Wiring](Anh_thu_nghiem/hardware_wiring.jpg)

**4. Kết quả thử nghiệm thực tế:**

![Hardware Result](Anh_thu_nghiem/hardware_result.jpg)

*Thay các đường dẫn hình ảnh minh họa bằng tên ảnh thực tế sau khi tải ảnh lên GitHub.*

---

## 6. Hướng dẫn chạy thiết kế

### 6.1. Phần mềm cần thiết

- Xilinx Vivado 2022.2.
- Bo mạch FPGA Digilent Arty A7-35T.
- Cảm biến ánh sáng BH1750.
- LED và điện trở 220Ω.

### 6.2. Các bước thực hiện

1. Mở Vivado 2022.2 và tạo project mới cho FPGA Arty A7-35T.
2. Thêm các tệp VHDL trong thư mục `Mã VHDL/` vào Design Sources.
3. Chọn `top.vhd` làm Top Module.
4. Thêm tệp ràng buộc chân `top.xdc`.
5. Thực hiện **Run Synthesis**.
6. Thực hiện **Run Implementation**.
7. Chọn **Generate Bitstream**.
8. Kết nối bo mạch Arty A7-35T với máy tính qua USB.
9. Mở Hardware Manager và nạp file Bitstream xuống FPGA.
10. Quan sát hoạt động của cảm biến BH1750 và độ sáng LED.

---

## 7. Kết luận

Đề tài ứng dụng giao tiếp I2C để thu thập dữ liệu từ cảm biến ánh sáng BH1750 và sử dụng phương pháp PWM để điều khiển độ sáng LED trên FPGA Arty A7-35T.

Thông qua quá trình thực hiện, đề tài giúp tìm hiểu cách thiết kế các module VHDL, xây dựng giao tiếp I2C, xử lý dữ liệu cảm biến và điều khiển thiết bị ngoại vi bằng FPGA.
