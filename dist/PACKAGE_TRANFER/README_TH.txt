# คู่มือใช้งาน PACKAGE_TRANFER

## ขั้นตอนติดตั้งบนเครื่องใหม่
1. คัดลอกโฟลเดอร์ `PACKAGE_TRANFER` หรือไฟล์ `PACKAGE_TRANFER.zip` ไปยังเครื่องปลายทาง แล้วแตกไฟล์ (ถ้าเป็น .zip ให้แตกก่อน).
2. เปิด PowerShell หรือ Command Prompt ไปยังตำแหน่งโฟลเดอร์ที่แตกไฟล์แล้ว.
3. รัน `scripts\Run_Bootstrap.bat` หนึ่งครั้งเพื่อสร้าง virtual environment (`.venv`) และติดตั้งแพ็กเกจตาม `requirements.txt`.
4. เมื่อ bootstrap สำเร็จ สามารถเลือกใช้งานไฟล์ `.bat` ที่เตรียมไว้ได้ทันที หรือเรียก `scripts\Run_Robot_Standalone.bat <uat|prod> <path_to_suite>` เพื่อตั้งค่าตามต้องการ.
5. ผลลัพธ์จากการรัน (`output.xml`, `log.html`, `report.html`) จะถูกสร้างไว้ในโฟลเดอร์นี้ทุกครั้ง ควรลบหรือย้ายก่อนการรันรอบถัดไปเพื่อความเรียบร้อย.

## ไฟล์ .bat ที่ให้มาครบชุด
- `Run_Bootstrap.bat`, `Run_Robot_Standalone.bat`
- ชุด UAT: `UAT_after_process(0300).bat`, `UAT_after_process_SBT(0300).bat`, `UAT_after_process_VAT(0300).bat`, `UAT_consider(1710).bat`, `UAT_getRequestFormK10(0530).bat`, `UAT_rd-vatintra-pp06-service(1730).bat`, `UAT_transfer_(1700).bat`, `UAT_transfer_(2359).bat`, `UAT_transfer_1700_PP01.bat`, `UAT_transfer_1700_PP09.bat`
- ชุด PROD: `PROD_after_process(0300).bat`, `PROD_after_process_SBT(0300).bat`, `PROD_after_process_VAT(0300).bat`, `PROD_consider(1710).bat`, `PROD_getRequestFormK10(0530).bat`, `PROD_rd-vatintra-pp06-service(1730).bat`, `PROD_transfer_(1700).bat`, `PROD_transfer_(2359).bat`, `PROD_transfer_1700_PP01.bat`, `PROD_transfer_1700_PP09.bat`

ไฟล์เหล่านี้อ้างอิงชุดทดสอบและข้อมูล JSON ที่อยู่ในโฟลเดอร์ `suites/` และ `data/` ซึ่งถูกคัดลอกมาครบถ้วนเรียบร้อยแล้ว (after_process, consider, rd-vatintra-pp06-service, rd-vatsbtintra-evs-service และ transfer).

## เคล็ดลับเพิ่มเติม
- หาก Windows บล็อกสคริปต์ PowerShell ให้รัน `Unblock-File .\bootstrap.ps1` หรือเปิด PowerShell แล้วใช้ `Set-ExecutionPolicy -Scope Process Bypass` ชั่วคราว.
- สามารถลบโฟลเดอร์ `.venv` เพื่อรีเซ็ตสภาพแวดล้อม และรัน `Run_Bootstrap.bat` ใหม่ได้ทุกเมื่อ.
