# API WITH ROBOT – คู่มือการใช้งานและเตรียมเครื่องใหม่

เอกสารฉบับนี้รวบรวมทุกขั้นตอนที่จำเป็นสำหรับติดตั้ง เตรียมสภาพแวดล้อม และใช้งานชุดทดสอบ Robot Framework พร้อมระบบแจ้งเตือน Telegram (ทดแทนระบบ LINE OA เดิม) และการอัปโหลด log ไปยัง Google Drive ให้พร้อมสำหรับการใช้งานบนเครื่องใหม่หรือเครื่องเดิมที่ต้องการรีเฟรช

---

## 1. โครงสร้างโปรเจ็กต์ (ลำดับโฟลเดอร์สำคัญ)

```
D:\API WITH ROBOT
├── data/                    ไฟล์ JSON payload สำหรับแต่ละชุด
├── log_data/                Log รายวัน (ซิงก์ขึ้น Drive ผ่าน rclone)
├── resources/               คีย์เวิร์ดและรีซอร์สร่วม เช่น line_oa.robot
├── scripts/                 สคริปต์ PowerShell / Batch / เครื่องมืออื่น
│   ├── *.bat                ตัวเรียกใช้งานชุดทดสอบตามสิ่งแวดล้อม
│   ├── line_oa.env          ค่า Telegram bot token / chat id สำหรับแจ้งเตือน
│   └── setup_new_machine.bat สคริปต์ตั้งค่าบนเครื่องใหม่
├── suites/                  Robot suites ทั้งหมด (after_process, transfer ฯลฯ)
├── tools/rclone/            rclone.exe และไฟล์ประกอบ
├── README_PROJECT_STRUCTURE.md (เอกสารฉบับนี้)
├── requirements.txt         รายการ Python packages
└── .venv/                   Virtual environment (สร้างเมื่อ setup)
```

---

## 2. ความต้องการก่อนใช้งาน

- Windows 10/11 ที่สามารถรัน PowerShell และ CMD ได้
- ติดตั้ง **Python 3.10 ขึ้นไป** และอยู่บน `PATH`
- สิทธิ์ในการติดตั้ง/รันโปรแกรม (Admin อาจจำเป็นในบางกรณี เช่น ตั้งค่า rclone ครั้งแรก)
- บัญชี **Telegram Bot** (สร้างด้วย @BotFather)
- บัญชี Google Drive (ใช้งานร่วมกับ rclone)

---

## 3. ขั้นตอนเตรียมเครื่องใหม่ (One-time Setup)

> หากต้องใช้งานหลายเครื่อง ให้คัดลอกทั้งโฟลเดอร์ `D:\API WITH ROBOT` จากเครื่องต้นทาง (รวม `tools\rclone`, `scripts\line_oa.env`, `log_data` ฯลฯ) ไปยังเครื่องเป้าหมายก่อน จากนั้นทำตามขั้นตอนนี้

1. **เปิด PowerShell** แล้ว `cd` ไปยัง `D:\API WITH ROBOT\scripts`
2. รันคำสั่ง
   ```powershell
   .\setup_new_machine.bat
   ```
3. สคริปต์จะตรวจและทำสิ่งต่อไปนี้ให้โดยอัตโนมัติ
   - ตรวจพบ Python และสร้าง virtual environment (`.venv`) พร้อมติดตั้งแพ็กเกจจาก `requirements.txt`
   - เตือนหากไม่พบไฟล์ `scripts\line_oa.env`
   - ตรวจว่ามี `tools\rclone\rclone.exe` และ remote `rclone_gdrice` ใน `%APPDATA%\rclone\rclone.conf`
4. หากสคริปต์เตือนเรื่อง rclone ให้ตั้งค่าตามข้อ 5 ด้านล่าง
5. ตรวจและแก้ไฟล์ `scripts\line_oa.env` ให้เรียบร้อย (รายละเอียดในหัวข้อ 5)

> **หมายเหตุ:** หาก Python ยังไม่พร้อมหรือสคริปต์พบ error จะขึ้นข้อความ `[ERROR] ...` และจบการทำงาน ให้แก้ไขตามคำแนะนำแล้วรันใหม่

---

## 4. ตั้งค่า rclone เพื่ออัปโหลด log

> Project ใช้ rclone เพื่ออัปโหลดโฟลเดอร์ `log_data` ไปยัง Google Drive ID `1b5H9rQ9pGMbXYsGHIl1i2nZh0VvLawM6` ภายใต้โฟลเดอร์ย่อยตามวันที่ (`YYYYMMDD`)

### 4.1 หากนำ config เดิมมาจากเครื่องอื่น

1. copy ไฟล์ `%APPDATA%\rclone\rclone.conf` จากเครื่องต้นทาง (เช่น `C:\Users\<ชื่อ>\AppData\Roaming\rclone\rclone.conf`)
2. นำไปวางไดเร็กทอรีเดียวกันบนเครื่องใหม่
3. ทดสอบ
   ```powershell
   & "D:\API WITH ROBOT\tools\rclone\rclone.exe" --config "C:\Users\<Lenovo>\AppData\Roaming\rclone\rclone.conf" ls rclone_gdrice:
   ```
   หากเห็นรายการไฟล์/ไม่มี error แปลว่าพร้อมใช้งาน

### 4.2 หากต้องสร้าง remote ใหม่

1. เปิด PowerShell
   ```powershell
   & "D:\API WITH ROBOT\tools\rclone\rclone.exe" config
   ```
2. สร้าง remote ชื่อ `rclone_gdrice` (ประเภท `drive`), ใส่ `client_id` / `client_secret` ของ Google OAuth ที่เตรียมไว้
3. เลือก scope `drive` (full access) และอนุญาตผ่านเบราว์เซอร์
4. เมื่อตั้งค่าเสร็จ ให้แก้ไฟล์ `rclone.conf` (หัวข้อ `[rclone_gdrice]`) ดังนี้
   ```ini
   [rclone_gdrice]
   type = drive
   client_id = ...
   client_secret = ...
   scope = drive
   # root_folder_id = ...   ← ลบหรือคอมเมนต์ หากมีค่าเดิม
   token = {...}
   ```
5. ทดสอบด้วยคำสั่ง `ls` เหมือนข้อ 4.1

> หลังตั้งค่าเสร็จ rclone จะถูกเรียกอัตโนมัติจาก `.bat` เพื่อ sync log ทุกครั้งที่ Robot รันสำเร็จ

---

## 5. ตั้งค่า Telegram แจ้งเตือน

ไฟล์ `scripts\line_oa.env` ต้องมีค่าใหม่สำหรับ Telegram
```
TELEGRAM_BOT_TOKEN=xxxxxxxxxxxx
TELEGRAM_CHAT_ID=123456789
```

อธิบายค่า
- `TELEGRAM_BOT_TOKEN` : token จาก BotFather ของ Telegram
- `TELEGRAM_CHAT_ID` : chat id ของผู้รับ (ค่าเป็นตัวเลข หรือ `-100...` สำหรับ group/supergroup)

เมื่อค่าเหล่านี้ถูกตั้งไว้ ชุดทดสอบจะส่งข้อความแจ้งผล (รวมถึงลิงก์ Google Drive และพาธ log ในเครื่อง) เข้าหาผู้รับทุกครั้งที่เรียก `Notify Line Response` ใน suites โดยจะใช้ Telegram เป็นหลัก

---

## 6. การรันชุดทดสอบ

### 6.1 ผ่านสคริปต์ `.bat` (รองรับ UAT/PROD)

ทุก `.bat` ที่ปรับล่าสุดจะ:
- โหลด ENV สำหรับ Telegram
- รัน Robot suite ตามชนิดงาน
- หากสำเร็จ (`exit code 0`) จะใช้ rclone อัปโหลดโฟลเดอร์ `log_data` ไปยัง Google Drive ID `1b5H9rQ9pGMbXYsGHIl1i2nZh0VvLawM6` ภายใต้โฟลเดอร์ย่อย `%DATESTAMP%`
- เปิดหน้าต่างค้างไว้ให้กดคีย์เพื่อปิด

รายชื่อชุดหลัก (สำหรับ UAT และ PROD):

| ประเภทงาน | UAT `.bat` | PROD `.bat` | Robot Suite ที่รัน |
|------------|-------------|--------------|--------------------|
| After Process รวม | `UAT_after_process(0300).bat` | `PROD_after_process(0300).bat` | `suites/after_process` |
| After Process – VAT | `UAT_after_process_VAT(0300).bat` | `PROD_after_process_VAT(0300).bat` | `JobUpdateDataAfterProcessOn0300_VAT.robot` |
| After Process – SBT | `UAT_after_process_SBT(0300).bat` | `PROD_after_process_SBT(0300).bat` | `JobUpdateDataAfterProcessOn0300_SBT.robot` |
| Consider | `UAT_consider(1710).bat` | `PROD_consider(1710).bat` | `JobUpdateConsiderProcessAt1715.robot` |
| getRequestFormK10 | `UAT_getRequestFormK10(0530).bat` | `PROD_getRequestFormK10(0530).bat` | `getRequestFormK10.robot` |
| rd-vatintra-pp06-service | `UAT_rd-vatintra-pp06-service(1730).bat` | `PROD_rd-vatintra-pp06-service(1730).bat` | `rd-vatintra-pp06-service.robot` |
| Transfer* | `UAT_transfer_(2359).bat` / `...` | `PROD_transfer_(2359).bat` / `...` | กลุ่ม `suites/transfer/...` |

\* สคริปต์ transfer ได้รับการปรับรูปแบบในลักษณะเดียวกัน (แจ้งผลผ่าน Telegram + sync log)

> **เคล็ดลับ:** `.bat` ทุกตัวจะแจ้ง WARNING หากไม่พบค่า `TELEGRAM_BOT_TOKEN` / `TELEGRAM_CHAT_ID` ใน `line_oa.env` – ตั้งค่าให้ครบก่อนรัน

### 6.2 รันโดยตรงด้วย Robot

```
robot -v ENV_NAME:uat suites/after_process
robot -v ENV_NAME:prod suites/transfer/jobTransferDataInternetOn2359.robot
```

หากรันด้วยคำสั่ง Robot ตรง ๆ จะไม่มีขั้นตอนอัปโหลด log หรือแจ้ง Telegram ให้อัตโนมัติ (ต้องจัดการเองหลังรัน)

---

## 7. ระบบ Telegram Notification

`resources/line_oa.robot` มีคีย์เวิร์ดกลาง:
- `Load Line OA Settings` – โหลด `TELEGRAM_BOT_TOKEN` / `TELEGRAM_CHAT_ID`
- `Notify Line Response` – ส่งผลลัพธ์ API ไปยัง Telegram พร้อมข้อมูล:
  - Environment / Endpoint / HTTP Status
  - สรุปจำนวนข้อความย่อย (response ยาว > 3,900 ตัวอักษร จะถูกตัดเป็นหลายส่วน)
  - ลิงก์ Google Drive (`NOTIFICATION_LOG_BASE_URL`) และพาธไฟล์ log ในเครื่อง (`Local Log: ...`)
  - รองรับสภาพแวดล้อม `prod` และ `uat` (environment อื่นจะถูกข้ามเพื่อกันสแปม)

หากเห็นข้อความ “Telegram notification skipped…” ใน log ให้ตรวจ `line_oa.env` หรือค่า `ENV_NAME` ว่าอยู่ในรายการที่อนุญาตหรือไม่

---

## 8. ระบบเก็บ log และซิงก์ขึ้น Google Drive

- ทุก suite จะสร้าง log ที่ `log_data/all/YYYYMMDD/<group>/log_...txt`
- เมื่อ `.bat` รันสำเร็จ → rclone จะอัปโหลดทั้งโฟลเดอร์ `log_data` ไปยัง Drive ID `1b5H9rQ9pGMbXYsGHIl1i2nZh0VvLawM6` ภายใต้โฟลเดอร์ `/YYYYMMDD`
- สามารถตรวจสอบไฟล์ใน Drive ได้จากลิงก์ที่ส่งทาง Telegram หรือเปิด Drive ตรง ๆ
- หากต้อง sync เฉพาะบางส่วน ให้ปรับคำสั่ง rclone ใน `.bat` ได้ตามต้องการ (เช่น เปลี่ยนเป็น `sync` หรือระบุพาธย่อยอื่น)

---

## 9. เครื่องมือเสริมและงานบำรุงรักษา

| คำสั่ง | หน้าที่ |
|--------|---------|
| `python scripts/validate_json.py` | ตรวจ JSON payload ถูกต้อง |
| `python scripts/cleanup_unused_json.py` | ตรวจไฟล์ JSON ที่ไม่ได้ใช้ (dry run) |
| `python scripts/cleanup_unused_json.py --apply` | ย้าย JSON ที่ไม่ได้ใช้ไป backup |
| `python tools/archive_logs.py` | รวม log เก่าตามช่วงเวลา |
| PowerShell Scheduler (`scripts/register_*.ps1`) | สร้าง task Scheduler สำหรับรันประจำวัน |

---

## 10. Troubleshooting

| อาการ | วิธีแก้ |
|-------|---------|
| Robot ขึ้น `[WARN] TELEGRAM_* not set` | ตรวจไฟล์ `scripts\line_oa.env` |
| Telegram ไม่ได้รับข้อความ | ตรวจ log ดูว่า `Notify Line Response` ส่งสถานะ 200 หรือไม่ / token หมดอายุ |
| rclone ขึ้น `insufficientScopes` | รัน `rclone config reconnect rclone_gdrice:` แล้วเลือก scope = `drive` |
| rclone ขึ้น `Access blocked` | เพิ่มอีเมลของผู้ใช้งานเข้าไปใน **Test Users** ของ OAuth หรือใช้ service account |
| `.bat` จบด้วย error | ดูรหัส `EXITCODE` ที่แสดง และ log ใน `log_data` เพื่อวิเคราะห์ต่อ |
| ไม่มี Python หรือ pip | ติดตั้ง Python 3.10+ จาก python.org และเลือก “Add to PATH” |
| ใช้เครื่องใหม่แล้ว log ไม่ขึ้น Drive | ตรวจไฟล์ config rclone, ตรวจว่าตำแหน่ง `tools\rclone\rclone.exe` ยังอยู่เดิม |

---

## 11. สรุปการเตรียมเครื่องใหม่แบบย่อ

1. คัดลอกโฟลเดอร์โปรเจ็กต์ทั้งหมด
2. รัน `scripts\setup_new_machine.bat`
3. ตั้งค่า `scripts\line_oa.env`
4. ตั้งค่า/ตรวจ rclone remote `rclone_gdrice`
5. รัน `.bat` ที่ต้องการ → ตรวจ Telegram + Drive ว่าผลลัพธ์ถูกส่งและเก็บ log ครบ

พร้อมใช้งาน! หากต้องการปรับแต่ง (เช่น เพิ่มชุดใหม่หรือตั้ง Scheduler) ให้ดูหัวข้ออื่นในเอกสารนี้ประกอบครับ
