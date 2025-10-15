คู่มือใช้งานชุดทดสอบย่อย (PP01 / PP09)
=====================================

1. คัดลอกโฟลเดอร์ `robot_runner_20250925_184401` ไปยังเครื่องปลายทาง (ไม่จำเป็นต้องนำโฟลเดอร์อื่นไปด้วย).
2. เปิด PowerShell หรือ Command Prompt ที่ตำแหน่งโฟลเดอร์นี้.
3. รัน `scripts\Run_Bootstrap.bat` หนึ่งครั้งเพื่อสร้าง virtual environment และติดตั้งโมดูลที่จำเป็น.
4. เมื่อตั้งค่าสำเร็จ สามารถรันได้สองรูปแบบ:
   - ใช้ไฟล์สำหรับงานคงที่ เช่น `scripts\UAT_transfer_1700_PP01.bat`, `scripts\PROD_transfer_1700_PP09.bat` เป็นต้น.
   - หรือใช้ไฟล์ `scripts\Run_Robot_Standalone.bat <uat|prod> <path_to_suite>` เพื่อเลือกไฟล์ `.robot` เอง (เช่น `Run_Robot_Standalone.bat uat suites/transfer/jobTransferDataInternetOn1700(PP01).robot`).
5. ผลลัพธ์ (`output.xml`, `log.html`, `report.html`) จะถูกสร้างไว้ในโฟลเดอร์เดียวกันนี้ สามารถลบก่อนรอบถัดไปได้เพื่อความเรียบร้อย.

ข้อมูลที่บรรจุในแพ็กเกจนี้
---------------------------
- สคริปต์เฉพาะสำหรับงาน transfer เวลา 17:00 (เวอร์ชัน PP01 / PP09 ทั้ง UAT และ PROD).
- ไฟล์ Robot Framework ที่เกี่ยวข้อง (`suites/transfer`).
- ไฟล์ข้อมูล JSON ที่จำเป็นต่อการยิง API (`data/transfer`).
- `bootstrap.ps1` และ `requirements.txt` สำหรับตั้งค่าระบบ.

เคล็ดลับ
--------
- หาก Windows บล็อกสคริปต์ ให้รันคำสั่ง `Unblock-File .\bootstrap.ps1` ใน PowerShell หนึ่งครั้ง.
- สามารถลบโฟลเดอร์ `.venv` แล้วรัน bootstrap ใหม่ได้ทุกเมื่อ หากต้องการเริ่มสภาพแวดล้อมใหม่.
