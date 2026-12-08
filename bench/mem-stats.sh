#!/usr/bin/env bash
# รันบน Mac: นับบรรทัดและคำนวณ mean ± SD ของไฟล์ผล RAM ล่าสุด (หรือไฟล์ที่ระบุ)
# วิธีใช้: ./bench/mem-stats.sh [ไฟล์.csv]
F=${1:-$(ls -t bench/final/mem-*.csv | head -1)}
echo "ไฟล์: $F"
echo "จำนวนบรรทัด: $(grep -c . "$F") (5 รอบต้องได้ 31)"
awk -F, 'NR>1{k=$1","$3;n[k]++;s[k]+=$4;q[k]+=$4*$4}END{for(k in n){m=s[k]/n[k];v=(n[k]>1)?(q[k]-n[k]*m*m)/(n[k]-1):0;printf "%-22s %.2f ± %.2f\n",k,m,(v>0?sqrt(v):0)}}' "$F" | sort
