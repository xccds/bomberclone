shader_type canvas_item;

uniform sampler2D sample_tex; // 噪声图
uniform float threshold = 0.5; // 外部控制溶解进度
uniform float edge_width = 0.4; // 边缘宽度
uniform vec4 edge_color :source_color; // 炽热边缘颜色（橙黄）
uniform float edge_intensity = 2.0; // 边缘亮度增强系数

void fragment() {
    // 噪声控制
    float noise = texture(sample_tex, UV).r;
    // 主贴图颜色
    vec4 base_color = texture(TEXTURE, UV);
    // 计算噪声值与阈值的差异
    float diff = noise - threshold;
    // 溶解逻辑：低于阈值则透明
    if (diff < 0.0) {
        discard;
    }
    // 计算边缘权重（越接近阈值越亮）
    float edge = smoothstep(0.0, edge_width, diff);
    // 计算最终颜色：
    // 边缘部分混合火烧色（edge_color）
    vec3 final_color = mix(edge_color.rgb * edge_intensity, base_color.rgb, edge);
    COLOR = vec4(final_color, base_color.a);
}
