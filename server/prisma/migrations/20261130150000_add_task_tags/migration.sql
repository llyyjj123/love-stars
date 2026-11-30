-- 任务模板标签：抽卡分层配额 / 场景门控 / 深度任务限频的数据基础
ALTER TABLE "Task" ADD COLUMN "taskType" TEXT;
ALTER TABLE "Task" ADD COLUMN "duration" TEXT;
ALTER TABLE "Task" ADD COLUMN "scene" TEXT;
ALTER TABLE "Task" ADD COLUMN "budget" INTEGER;
ALTER TABLE "Task" ADD COLUMN "load" TEXT;

-- 抽卡历史：冷却期、类型配额、深度任务间隔都靠它统计
CREATE TABLE "TaskDraw" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "taskId" TEXT NOT NULL,
    "templateId" TEXT NOT NULL,
    "taskType" TEXT NOT NULL,
    "load" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "TaskDraw_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "TaskDraw_userId_createdAt_idx" ON "TaskDraw"("userId", "createdAt");
CREATE INDEX "TaskDraw_userId_templateId_idx" ON "TaskDraw"("userId", "templateId");
