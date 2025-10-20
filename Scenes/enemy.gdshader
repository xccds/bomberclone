shader_type canvas_item;

uniform vec2 fragment_number = vec2(10.0, 10.0);
uniform float dissolve_state : hint_range(0.0, 1.0, 0.01);
uniform float random_strength : hint_range(0.0, 2.0, 0.01) = 0.5;

// 随机数生成（0~1）
float hash(vec2 p) {
    return fract(sin(dot(p, vec2(12.9898,78.233))) * 43758.5453);
}

vec2 random_dir(vec2 p) {
    float angle = hash(p) * 6.2831853; // 0~2π
    return vec2(cos(angle), sin(angle));
}

void fragment() {
    // 当前格子的整数 ID
    vec2 grid_id = floor(UV * fragment_number);

    // 随机方向
    vec2 dir = random_dir(grid_id);

    // 飞散偏移量（dissolve_state 越小，偏移越大）
    float t = 1.0 - dissolve_state; // 0→1
    vec2 offset = dir * t * random_strength / fragment_number;

    // 修改采样 UV（让小块飞散）
    vec2 uv_shifted = UV + offset;

    // 计算小块局部坐标和圆形遮罩
    vec2 pixelFract = fract(uv_shifted * fragment_number);
    float pixelDistance = distance(pixelFract, vec2(0.5, 0.5));

    // step 控制透明度
    COLOR = texture(TEXTURE, uv_shifted);
    COLOR.a *= step(pixelDistance, dissolve_state);
}