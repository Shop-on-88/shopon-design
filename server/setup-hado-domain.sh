#!/usr/bin/env bash
# HADO 새 주소 hadodesign.online 연결 (옛 주소 design.shoponph.online 은 새 주소로 넘겨 줌)
set -e
NEW=hadodesign.online
OLD=design.shoponph.online
WEB=/var/www/shopon-design

cat > /etc/nginx/sites-available/$NEW <<EOF
server {
    listen 80;
    server_name $NEW www.$NEW;
    root $WEB;
    index index.html;
    location /api/inquiry { proxy_pass http://127.0.0.1:8095; proxy_set_header X-Real-IP \$remote_addr; client_max_body_size 16k; }
    location / { try_files \$uri \$uri/ =404; }
}
EOF
ln -sf /etc/nginx/sites-available/$NEW /etc/nginx/sites-enabled/$NEW
nginx -t && systemctl reload nginx

if ! certbot --nginx -d $NEW -d www.$NEW --non-interactive --redirect --keep-until-expiring; then
  echo "인증서 발급 실패: 새 주소가 아직 서버로 연결되지 않았어요. 위 메시지를 Claude에게 보내 주세요"
  exit 1
fi

# 옛 주소로 들어오면 새 주소로 넘겨 줌 (상담 신청 API는 그대로 둠)
OC=/etc/nginx/sites-available/$OLD
cp $OC /root/shopon/design-secret/nginx-old-backup.conf
sed -i "s#location / { try_files \$uri \$uri/ =404; }#location / { return 301 https://$NEW\$request_uri; }#" $OC
nginx -t && systemctl reload nginx

echo "완료: https://$NEW"
