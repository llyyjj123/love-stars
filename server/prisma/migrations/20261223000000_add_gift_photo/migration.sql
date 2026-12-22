-- 小纸条支持附一张图片（可选）
-- 与任务提交、兑现照片一致：只存 /media 返回的 URL，图片文件本身仍在 MEDIA_ROOT
ALTER TABLE "Gift" ADD COLUMN IF NOT EXISTS "photoUrl" TEXT;
