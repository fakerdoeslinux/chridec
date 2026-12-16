#!/usr/bin/env bash
# Deploy fakrsearx to S3 so it is reachable like:
#   https://s3.amazonaws.com/<BUCKET>/index.html
#
# Prereqs:
#   - AWS CLI installed and configured: aws configure
#   - A bucket you control (name must be globally unique)
#
# Usage:
#   ./deploy-s3.sh chridec us-east-1
#   (bucket name, optional region)

set -euo pipefail
BUCKET="${1:-}"
REGION="${2:-us-east-1}"
DIR="$(cd "$(dirname "$0")" && pwd)"

if [[ -z "$BUCKET" ]]; then
  echo "Usage: $0 <bucket-name> [region]"
  echo "Example: $0 chridec us-east-1"
  exit 1
fi

echo "[1/4] Creating bucket (if needed)..."
if aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null; then
  echo "Bucket exists: $BUCKET"
else
  if [[ "$REGION" == "us-east-1" ]]; then
    aws s3api create-bucket --bucket "$BUCKET"
  else
    aws s3api create-bucket --bucket "$BUCKET" --region "$REGION" \
      --create-bucket-configuration "LocationConstraint=$REGION"
  fi
fi

echo "[2/4] Disabling public-access block (needed for public object URLs)..."
aws s3api put-public-access-block --bucket "$BUCKET" --public-access-block-configuration \
  BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false || true

echo "[3/4] Uploading site files..."
aws s3 sync "$DIR" "s3://$BUCKET/" \
  --exclude ".git/*" --exclude "deploy-s3.sh" --exclude "*.log" \
  --cache-control "no-cache"

# Ensure correct content types for key files
aws s3 cp "$DIR/index.html" "s3://$BUCKET/index.html" --content-type "text/html; charset=utf-8" --cache-control "no-cache"
aws s3 cp "$DIR/play.html" "s3://$BUCKET/play.html" --content-type "text/html; charset=utf-8" --cache-control "no-cache"
aws s3 cp "$DIR/sw.js" "s3://$BUCKET/sw.js" --content-type "application/javascript; charset=utf-8" --cache-control "no-cache"
aws s3 cp "$DIR/bareworker.js" "s3://$BUCKET/bareworker.js" --content-type "application/javascript; charset=utf-8" --cache-control "no-cache"
aws s3 cp "$DIR/games-data.json" "s3://$BUCKET/games-data.json" --content-type "application/json; charset=utf-8" --cache-control "no-cache"

echo "[4/4] Applying public-read bucket policy..."
cat > /tmp/fakrsearx-s3-policy.json <<POLICY
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "PublicReadGetObject",
      "Effect": "Allow",
      "Principal": "*",
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::$BUCKET/*"
    }
  ]
}
POLICY
aws s3api put-bucket-policy --bucket "$BUCKET" --policy file:///tmp/fakrsearx-s3-policy.json

echo
echo "Done."
echo "Public URL (path-style): https://s3.amazonaws.com/$BUCKET/index.html"
echo "Also try (virtual-hosted): https://$BUCKET.s3.amazonaws.com/index.html"
echo "If you used a prefix/folder, include it in the URL path."
