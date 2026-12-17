// R stores focused sunlight. G and B are low and high frequency current masks.
uniform sampler2D light_field : repeat_enable, filter_linear_mipmap;

float creek_bank(float z) {
    return 8.0 + 0.40 * sin(z * .67) + .23 * sin(z * 1.14 + .4);
}

float bed_light(vec2 p, float t) {
    vec2 uv = p * vec2(.30, .24);
    uv += vec2(.055 * sin(1.6*p.y + .47*t), .033 * cos(1.9*p.x - .35*t));
    float wide = texture(light_field, uv + vec2(.009,-.032)*t).r;
    float small = texture(light_field, uv.yx * 1.58 + vec2(-.019,.024)*t + vec2(.31,.17)).r;
    return wide * (.52 + .43*small) + .16*small;
}
