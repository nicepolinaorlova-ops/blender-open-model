import lib-pbr.glsl
import lib-utils.glsl
import lib-bent-normal.glsl
import lib-sss.glsl
import lib-pom.glsl

//: param auto channel_basecolor
uniform SamplerSparse eye_color;
//: param custom { "default": 0.145, "min": 0.06, "max": 0.40, "label": "Cornea roughness" }
uniform float cornea_roughness;
//: param custom { "default": 0.42, "min": 0.0, "max": 1.0, "label": "Amber depth" }
uniform float amber_depth;
//: param custom { "default": 0.65, "min": 0.0, "max": 1.5, "label": "Cornea reflection" }
uniform float reflection_gain;
//: param custom { "default": 1.25, "min": 0.0, "max": 4.0, "label": "Iris glow" }
uniform float iris_glow;

void shade(V2F inputs)
{
    vec3 pigment = getBaseColor(eye_color, inputs.sparse_coord);
    // Follow the painted amber pigment across UV islands and leave the sclera neutral.
    float iris = smoothstep(0.018, 0.20, pigment.r - pigment.b);
    vec3 viewDir = normalize(getEyeVec(inputs.position));
    vec3 surfaceNormal = normalize(inputs.normal);
    float facing = clamp(dot(surfaceNormal, viewDir), 0.0, 1.0);
    float depth = iris * amber_depth;
    vec3 amber = pigment * mix(vec3(1.0), vec3(1.16, 0.96, 0.80), depth);
    amber *= 1.0 - depth * (1.0 - facing) * 0.46;

    LocalVectors cornea = computeLocalFrame(inputs);
    float rough = mix(min(cornea_roughness + 0.055, 0.5), cornea_roughness, iris);
    float shadow = getShadowFactor();
    vec3 reflection = pbrComputeSpecular(cornea, vec3(0.025), rough, 1.0, 0.0);
    albedoOutput(amber);
    float gold = iris * smoothstep(0.08, 0.42, pigment.r);
    emissiveColorOutput(iris_glow * gold * pigment * vec3(1.0, 0.78, 0.43));
    diffuseShadingOutput(envIrradiance(surfaceNormal) * shadow);
    specularShadingOutput(reflection_gain * reflection * shadow);
}
