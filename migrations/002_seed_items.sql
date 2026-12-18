INSERT INTO items (sku, name, quantity, location) VALUES
  ('BOLT-M8',  'Hex bolt M8 x 40',    420, 'A-01'),
  ('NUT-M8',   'Hex nut M8',            8, 'A-02'),
  ('WASH-M8',  'Flat washer M8',      150, 'A-03'),
  ('DRILL-6',  'HSS drill bit 6 mm',    4, 'B-11'),
  ('GLOVE-L',  'Work gloves, size L',  36, 'C-02')
ON CONFLICT (sku) DO NOTHING;
