# 多设备同步

[English](SYNC.md) · **简体中文**

思栖的同步是**共享目录 + 快照变更集**，不依赖服务器。

## 使用方式

1. 在多台设备都能读写的目录中选一个同步目录（iCloud Drive、Dropbox、Syncthing、局域网共享盘等）。
2. 每台设备在「设置 → 数据 → 多设备同步」选择同一个目录。
3. 点「立即同步」；之后每次启动会自动同步一次。

macOS 沙盒下会保存 security-scoped bookmark，重启后仍能访问所选目录。

## 目录结构

```
<sync-root>/
  meta/<deviceId>/<timestamp>-<rand>.json          # 库/视图/关系/墓碑
  spaces/<spaceId>/<deviceId>/<timestamp>-<rand>.json
  blobs/<sha256>                                    # 附件二进制
  .sync/<deviceId>-applied.json                     # 已应用快照清单
```

- 每台设备只写自己的子目录，避免并发覆盖。
- 每次同步写入**完整快照**，并保留最近 12 份；中转设备也能把其他设备的修改继续传播。
- 读取后把相对路径记入 `applied`，避免重复应用。

## 记录格式

- 空间快照按表分组：`tagCategories / tags / templates / thoughts / attachments /
  comments / reactions / eventTypes / eventStatuses / events`。
- 每条记录含跨设备稳定的 `uid` 与 `updatedAt`。
- 思绪的标签与标签组以 `tagUids` / `categoryUids` 内联，随思绪版本一起 LWW。
- 附件只同步元数据，二进制按 sha256 内容寻址；接收端缺 blob 时跳过该附件，
  下一次同步再补齐。

## 合并规则

1. `updatedAt` 大者胜；相同则比较规范化 JSON 字典序，保证双方收敛。
2. 删除通过墓碑传播：
   - 空间库 `sync_tombstones(uid, entity, deletedAt)`
   - 管理库 `meta_tombstones(kind, id, deletedAt)`
3. 有墓碑的记录不会被旧快照复活；若记录更新时间晚于墓碑，视为删除后重建。
4. 标签组/标签按自然键对齐：
   - 内置心情组按 `builtin` 对齐；
   - 标签按 `(category, name)` 对齐，避免唯一索引冲突和重复标签。
5. 空间的本地文件名保留本机选择；新设备导入时使用 `roost-space-<id>`。

## 自动化

- 服务端没有轮询：打开应用或点「立即同步」时执行。
- 删除、归档、恢复、改日期、标签变更都会推进 `updatedAt`；
  标签关联变化会显式 touch 所属思绪。
- 表更新由 SQLite trigger 自动推进 `updated_at`；删除由 trigger 写墓碑。
  应用远端快照期间设置 `syncApplying=1` 抑制触发器。

## 已知边界

- 依赖设备时钟；时钟偏差过大时 LWW 可能选错版本。
- 没有冲突人工合并界面：同一字段的并发修改按最后写入胜出。
- 共享目录不是实时通道；两台设备需要各自同步一次才能看到对方。
- `blobs/` 目前不做垃圾回收：删除附件不会立即删除同步目录中的二进制，
  以避免其他设备尚未拉取时丢失内容。
- 移动端（Android/iOS）没有可直接读写的共享目录，同步入口仅桌面端可用。

## 功能开关

每个空间的 `feature_flags` 也随快照同步：按 `key` 合并、以
`updated_at` 做 LWW。删除自定义 key 目前不会传播到其他设备，
重新添加同名 key 会继续沿用较新的值。
