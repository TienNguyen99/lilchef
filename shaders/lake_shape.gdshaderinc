// Bờ hồ lớn phía nam (khớp tools/gen_village_map.py LAKE_Z và MapFeatures.lake_z): z của mép nước theo x.
// Bãi cát dốc từ mặt đất xuống nước trong lake_beach mét trước mép nước.
float lake_z(float x) {
	return 13.4 + 0.9 * sin(x * 0.33 + 0.5) + 0.4 * sin(x * 0.95 + 2.0);
}
const float lake_beach = 1.1;
