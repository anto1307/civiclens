-- seed.sql
-- CivicLens Phase 3: Bilingual (English + Tamil) reference issue categories.
-- Safe to run repeatedly (idempotent upsert on slug).

INSERT INTO public.issue_categories (
  slug,
  name_en,
  name_ta,
  description_en,
  description_ta,
  icon_name,
  color_hex,
  sort_order,
  is_active
)
VALUES
  (
    'pothole_road_damage',
    'Potholes & Road Damage',
    'குழிகள் & சாலை சேதம்',
    'Potholes, cracked asphalt, and damaged road surfaces.',
    'சாலைக் குழிகள், விரிசல்கள் மற்றும் சேதமடைந்த சாலைப் பகுதிகள்.',
    'construction',
    '#DC2626',
    10,
    true
  ),
  (
    'garbage_accumulation',
    'Garbage Accumulation',
    'குப்பைத் தேக்கம்',
    'Uncollected waste, overflowing bins, and illegal dumping.',
    'சேகரிக்கப்படாத குப்பைகள், நிரம்பி வழியும் தொட்டிகள் மற்றும் சட்டவிரோத கொட்டல்.',
    'delete_outline',
    '#D97706',
    20,
    true
  ),
  (
    'broken_streetlight',
    'Broken Streetlight',
    'பழுதான தெருவிளக்கு',
    'Non-working, flickering, or damaged public streetlights.',
    'செயல்படாத, மின்னும் அல்லது சேதமடைந்த பொதுத் தெருவிளக்குகள்.',
    'lightbulb_outline',
    '#CA8A04',
    30,
    true
  ),
  (
    'water_leakage',
    'Water Leakage',
    'குடிநீர் கசிவு',
    'Burst pipelines, leaking valves, and potable water wastage.',
    'உடைந்த குழாய்கள், கசியும் வால்வுகள் மற்றும் குடிநீர் வீணாகும் பிரச்சினைகள்.',
    'water_drop_outlined',
    '#0284C7',
    40,
    true
  ),
  (
    'drainage_sewage',
    'Drainage & Sewage',
    'கழிவுநீர் & வடிகால்',
    'Blocked stormwater drains, open manholes, and sewage overflow.',
    'அடைபட்ட மழைநீர் வடிகால், திறந்த பாதாள சாக்கடை மற்றும் கழிவுநீர் வழிதல்.',
    'waves',
    '#7C3AED',
    50,
    true
  ),
  (
    'footpath_encroachment',
    'Footpath & Encroachment',
    'நடைபாதை சேதம் & ஆக்கிரமிப்பு',
    'Broken sidewalks, missing slabs, or blocked pedestrian paths.',
    'சேதமடைந்த நடைபாதைகள் மற்றும் பாதசாரிகள் வழி ஆக்கிரமிப்புகள்.',
    'directions_walk',
    '#0D9488',
    60,
    true
  ),
  (
    'public_safety_hazard',
    'Public Safety Hazard',
    'பொதுப் பாதுகாப்பு அபாயம்',
    'Fallen trees, dangling wires, or immediate public hazards.',
    'விழுந்த மரங்கள், தொங்கும் மின்வயர்கள் அல்லது உடனடி ஆபத்துகள்.',
    'warning_amber_rounded',
    '#B91C1C',
    70,
    true
  ),
  (
    'other',
    'Other Civic Issue',
    'பிற குடிமைப் பிரச்சினைகள்',
    'Other local public-infrastructure issues not listed above.',
    'மேலே பட்டியலிடப்படாத பிற உள்ளூர் பொதுப் பிரச்சினைகள்.',
    'report_problem_outlined',
    '#2563EB',
    80,
    true
  )
ON CONFLICT (slug) DO UPDATE SET
  name_en = EXCLUDED.name_en,
  name_ta = EXCLUDED.name_ta,
  description_en = EXCLUDED.description_en,
  description_ta = EXCLUDED.description_ta,
  icon_name = EXCLUDED.icon_name,
  color_hex = EXCLUDED.color_hex,
  sort_order = EXCLUDED.sort_order,
  is_active = EXCLUDED.is_active;
