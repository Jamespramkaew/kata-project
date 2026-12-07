# Kata Containers for AI Agents — Security Demo

เดโมจำลองพฤติกรรม **AI Agent** ที่รันคำสั่งสำรวจและทดสอบความปลอดภัยบน Kubernetes เพื่อเปรียบเทียบระดับการแยกตัว (Isolation) ระหว่าง **runc** (Container ปกติ) กับ **Kata Containers** (MicroVM)

## ไฟล์ในโฟลเดอร์นี้
- `manifests.yaml` — Pod manifests สำหรับ `agent-sandbox-runc` และ `agent-sandbox-kata` (`runtimeClassName: kata`)
- `run-agent-demo.sh` — สคริปต์รันเดโมจำลอง AI Agent 3 สถานการณ์เทียบกันบน Terminal

## วิธีรัน Demo

```bash
cd agent-demo
chmod +x run-agent-demo.sh

# รันเดโมทั้งหมด (สร้าง Pod -> ทดสอบ 3 Scenarios -> ลบ Pod อัตโนมัติ)
./run-agent-demo.sh
```

### ตัวเลือกเพิ่มเติม
- **เก็บ Pod ไว้ดูต่อหลังรันเสร็จ:**
  ```bash
  ./run-agent-demo.sh --no-cleanup
  ```
- **ลบ Pod ที่ค้างอยู่ด้วยตนเอง:**
  ```bash
  ./run-agent-demo.sh --cleanup
  ```

## 3 สถานการณ์ที่ทดสอบ (Simulated AI Agent)
1. **Kernel & OS Isolation** — ตรวจสอบ `uname -r` และ `/proc/version` เพื่อพิสูจน์ว่า Kata ใช้ Guest VM Kernel แยกขาดจาก Host
2. **Hardware & Device Visibility** — ตรวจสอบ `/dev` และ `/proc/cpuinfo` เพื่อดูการแยกทรัพยากรฮาร์ดแวร์
3. **Privilege & Escape Surface** — ตรวจสอบ Capabilities (`CapEff`) และสิทธิ์การเข้าถึง socket/mount ของ Host
