#!/usr/bin/env bash
# รันบน Mac ก่อน ./bench/mem-run.sh : เช็กว่าพร้อมวัด RAM หรือยัง (อ่านอย่างเดียว ไม่สร้าง/ลบอะไร)
# วิธีใช้: ./bench/mem-preflight.sh   → ทุกข้อต้องเป็น ✅
KC=~/.kube/kata-config
KEY=~/.ssh/kata-key.pem
W=ubuntu@100.124.98.29
FAIL=0
ok(){ echo "✅ $*"; }
bad(){ echo "❌ $*"; FAIL=1; }
k(){ kubectl --kubeconfig "$KC" --request-timeout=10s "$@"; }
s(){ ssh -o ConnectTimeout=8 -o BatchMode=yes -i "$KEY" "$W" "$@"; }

# 1) Tailscale
if tailscale status >/dev/null 2>&1; then ok "Tailscale เปิดอยู่"; else bad "Tailscale ปิดอยู่ → เปิดแอป Tailscale ก่อน แล้วรันใหม่"; exit 1; fi

# 2) Kubernetes
NODES=$(k get nodes --no-headers 2>/dev/null)
if [ -z "$NODES" ]; then bad "ต่อ K3s ไม่ได้ (EC2 master อาจถูก Stop) → เปิด EC2 แล้วรันใหม่"; exit 1
elif [ "$(echo "$NODES" | grep -c ' Ready ')" -ge 2 ]; then ok "node Ready ครบ 2 เครื่อง"
else bad "node ยัง Ready ไม่ครบ:"; echo "$NODES"; fi

PODS=$(k get pods -A --no-headers 2>/dev/null | grep -v '^kube-system')
if [ -z "$PODS" ]; then ok "ไม่มี pod อื่นค้างอยู่ (นอก kube-system)"
else bad "มี pod อื่นรันอยู่ (Kata ทำให้ qemu ค้าง → mem-run.sh จะรอไม่จบ และค่า RAM ปน):"; echo "$PODS"
  echo "   → ปิดชั่วคราว: kubectl --kubeconfig $KC scale deploy --all --replicas=0 -n <namespace>"; fi

k get runtimeclass kata >/dev/null 2>&1 && ok "มี RuntimeClass kata" || bad "ไม่พบ RuntimeClass kata"

# 3) Worker
if ! s true 2>/dev/null; then bad "SSH เข้า worker ไม่ได้ (EC2 worker อาจถูก Stop)"
else
  ok "SSH เข้า worker ได้"
  Q=$(s 'pgrep -fc [/]opt/kata/bin/qemu-system || true')
  [ "$Q" = 0 ] && ok "ไม่มี VM ของ Kata ค้าง" || bad "มี qemu ค้าง $Q ตัว"
  NG=$(s 'pgrep -fc [n]ginx: || true')
  [ "$NG" = 0 ] && ok "ไม่มี nginx ค้างบน worker" || bad "มี nginx บน worker $NG process (จะถูกนับรวมใน runc)"
  LOAD=$(s "cut -d' ' -f1 /proc/loadavg")
  awk -v l="$LOAD" 'BEGIN{exit !(l<0.3)}' && ok "load = $LOAD (< 0.3)" || bad "load = $LOAD สูงเกิน 0.3 รอสักพัก"
  AV=$(s "free -m | awk '/Mem:/{print \$7}'")
  [ "$AV" -gt 6500 ] && ok "RAM available = $AV MB" || bad "RAM available = $AV MB (< 6500)"
  RMD5=$(s 'md5sum ~/bench-mem.sh 2>/dev/null | cut -d" " -f1')
  LMD5=$(md5 -q "$(dirname "$0")/bench-mem.sh")
  [ "$RMD5" = "$LMD5" ] && ok "~/bench-mem.sh บน worker ตรงกับใน repo" \
    || bad "~/bench-mem.sh บน worker ไม่มีหรือไม่ตรงกับ repo → scp -i $KEY bench/bench-mem.sh $W:~/ && ssh ... chmod +x bench-mem.sh"
  OLD=$(s 'ls results/mem-*.csv 2>/dev/null | wc -l')
  [ "$OLD" = 0 ] && ok "ไม่มีผลเก่าใน ~/results" \
    || bad "มีผลเก่า $OLD ไฟล์ใน ~/results (จะปนกับรอบใหม่) → ssh ... 'mkdir -p results/old && mv results/mem-*.csv results/old/'"
fi

echo
[ $FAIL = 0 ] && echo "🎉 พร้อมแล้ว รัน: ./bench/mem-run.sh" || { echo "⛔ ยังไม่พร้อม แก้ข้อที่ ❌ ก่อน"; exit 1; }
