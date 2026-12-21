
shader_type spatial;

render_mode blend_mix,
    cull_disabled,
    diffuse_lambert,
    specular_disabled;

uniform vec3 water_color :
    source_color = vec3(0.075, 0.43, 0.56);

uniform vec3 light_water_color :
    source_color = vec3(0.12, 0.56, 0.64);

varying vec3 world_position;

void vertex() {
    vec3 world = (
        MODEL_MATRIX * vec4(VERTEX, 1.0)
    ).xyz;

    float wave_a = sin(
        world.x * 0.55
        + TIME * 0.82
    ) * 0.032;

    float wave_b = cos(
        world.z * 0.61
        + TIME * 0.65
    ) * 0.026;

    float wave_c = sin(
        world.x * 0.27
        + world.z * 0.38
        + TIME * 0.48
    ) * 0.019;

    VERTEX.y += (
        wave_a + wave_b + wave_c
    );

    world_position = (
        MODEL_MATRIX * vec4(VERTEX, 1.0)
    ).xyz;

    NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
    float ripple_a = sin(
        world_position.x * 0.72
        + world_position.z * 0.48
        + TIME * 0.65
    );

    float ripple_b = cos(
        world_position.z * 0.81
        - world_position.x * 0.38
        + TIME * 0.52
    );

    float variation = (
        ripple_a * 0.10
        + ripple_b * 0.08
        + 0.38
    );

    vec3 color = mix(
        water_color,
        light_water_color,
        clamp(variation, 0.0, 1.0)
    );

    ALBEDO = color;

    ROUGHNESS = 0.86;
    SPECULAR = 0.0;

    ALPHA = 0.69;
}
