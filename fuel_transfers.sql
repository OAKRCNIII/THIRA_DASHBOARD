-- ถ่ายโอนน้ำมันระหว่างคัน — เช่น 72-2953 ยกน้ำมันให้ 72-1620 20 ลิตร
--
-- ย้ายเฉพาะ "ลิตร" เท่านั้น เงินค่าน้ำมันไม่ขยับ
-- (ค่าน้ำมันบันทึกไว้ที่คันที่ไปเติมปั๊มเหมือนเดิม — คุณ RCN ตัดสินใจ 21 ธ.ค. 69)
--
-- ผลต่อสมการน้ำมันของแต่ละรอบ:
--   ต้นทาง  required   += liters   (ยกให้คนอื่น = เหมือนใช้ไปเอง ต้องเติมคืน)
--   ปลายทาง totalRefill += liters   (รับมา = เหมือนได้เติม หนี้ลด)
-- รวมทั้งฝูงเป็นศูนย์เสมอ — ไม่สร้างและไม่ทำลายน้ำมัน

CREATE TABLE IF NOT EXISTS thira.fuel_transfers (
  id BIGSERIAL PRIMARY KEY,
  date DATE NOT NULL,
  from_plate TEXT NOT NULL REFERENCES thira.trucks(plate),   -- คันที่ยกน้ำมันให้
  to_plate   TEXT NOT NULL REFERENCES thira.trucks(plate),   -- คันที่รับน้ำมัน
  liters NUMERIC(8,2) NOT NULL CHECK (liters > 0),
  note TEXT,
  created_at TIMESTAMPTZ DEFAULT now(),
  created_by TEXT,                                           -- 'RCN' / 'INK'
  -- soft delete — กดลบแล้วแถวไม่หายจริง ขีดฆ่าไว้ใน log ว่าใครลบเมื่อไหร่
  -- ทุกหน้าที่คิดเลขน้ำมันต้องกรอง .is('deleted_at', null) เสมอ
  deleted_at TIMESTAMPTZ,
  deleted_by TEXT,
  CONSTRAINT fuel_transfers_not_self CHECK (from_plate <> to_plate)
);

-- ดึงด้วย or(from_plate.eq.X, to_plate.eq.X) + ช่วงวันที่ → index แยกสองทาง
CREATE INDEX IF NOT EXISTS idx_fuel_transfers_from ON thira.fuel_transfers(from_plate, date);
CREATE INDEX IF NOT EXISTS idx_fuel_transfers_to   ON thira.fuel_transfers(to_plate, date);
CREATE INDEX IF NOT EXISTS idx_fuel_transfers_date ON thira.fuel_transfers(date);

-- ถ้าเคยรันเวอร์ชันแรก (ยังไม่มี soft delete) ให้รันสองบรรทัดนี้เพิ่ม — รันซ้ำได้ไม่พัง
ALTER TABLE thira.fuel_transfers ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ;
ALTER TABLE thira.fuel_transfers ADD COLUMN IF NOT EXISTS deleted_by TEXT;

ALTER TABLE thira.fuel_transfers ENABLE ROW LEVEL SECURITY;

-- DROP ก่อนเสมอ เพื่อให้รันไฟล์นี้ซ้ำได้ไม่ error (CREATE POLICY ไม่มี IF NOT EXISTS)
DROP POLICY IF EXISTS "read_all"   ON thira.fuel_transfers;
DROP POLICY IF EXISTS "insert_all" ON thira.fuel_transfers;
DROP POLICY IF EXISTS "update_all" ON thira.fuel_transfers;
DROP POLICY IF EXISTS "delete_all" ON thira.fuel_transfers;

CREATE POLICY "read_all"   ON thira.fuel_transfers FOR SELECT USING (true);
CREATE POLICY "insert_all" ON thira.fuel_transfers FOR INSERT WITH CHECK (true);
CREATE POLICY "update_all" ON thira.fuel_transfers FOR UPDATE USING (true) WITH CHECK (true);
CREATE POLICY "delete_all" ON thira.fuel_transfers FOR DELETE USING (true);

-- grants for publishable key (anon role) to write — เหมือน thira.extra_trips
GRANT SELECT, INSERT, UPDATE, DELETE ON thira.fuel_transfers TO anon, authenticated;
GRANT USAGE, SELECT ON SEQUENCE thira.fuel_transfers_id_seq TO anon, authenticated;
