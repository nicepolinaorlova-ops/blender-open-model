import lib-pbr.glsl
import lib-sampler.glsl

//: param auto channel_basecolor
uniform SamplerSparse basecolor_tex;
//: param auto channel_roughness
uniform SamplerSparse roughness_tex;
//: param custom {"default":"AngelStrandFlow","default_color":[0.5,1,0.5,1],"label":"Карта направления","usage":"texture"}
uniform sampler2D strandFlow;
//: param custom {"label":"Ширина мягкого блика","default":0.27,"min":0.035,"max":0.8}
uniform float softWidth;
//: param custom {"label":"Смещение мягкого блика","default":-0.17,"min":-0.6,"max":0.6}
uniform float softShift;
//: param custom {"label":"Сила мягкого блика","default":0.48,"min":0,"max":2}
uniform float softGain;
//: param custom {"label":"Ширина узкого блика","default":0.085,"min":0.025,"max":0.5}
uniform float sharpWidth;
//: param custom {"label":"Смещение узкого блика","default":0.17,"min":-0.6,"max":0.6}
uniform float sharpShift;
//: param custom {"label":"Сила узкого блика","default":0.88,"min":0,"max":2}
uniform float sharpGain;
//: param custom {"label":"Поворот волокон","default":0,"min":-180,"max":180}
uniform float direction;
//: param custom {"label":"Частота волокон","default":47,"min":2,"max":150}
uniform float density;
//: param custom {"label":"Неровность блика","default":0.65,"min":0,"max":1}
uniform float breakup;
//: param custom {"label":"Поворот света относительно HDRI","default":18,"min":-180,"max":180}
uniform float keyAngle;
//: param custom {"default":[1.0,0.83,0.96],"label":"Цвет мягкого блика","widget":"color"}
uniform vec3 softTint;
//: param custom {"default":[1.0,0.96,1.0],"label":"Цвет узкого блика","widget":"color"}
uniform vec3 sharpTint;

float strandLobe(vec3 axis, vec3 h, float width) {
    float th = dot(axis,h);
    return pow(max(0.0001,1.0-th*th),0.69/(width*width));
}
void shade(V2F inputs) {
    LocalVectors f = computeLocalFrame(inputs);
    vec2 uv = inputs.tex_coord;
    vec2 flow = texture(strandFlow,uv).rg*2.0-1.0;
    flow = dot(flow,flow)>.003 ? normalize(flow) : vec2(0.,1.);
    float a=radians(direction);
    flow=mat2(cos(a),sin(a),-sin(a),cos(a))*flow;
    vec3 n=f.normal, v=f.eye;
    vec3 t=normalize(f.tangent*flow.x+f.bitangent*flow.y);
    float coord=uv.x*density, aa=1.-smoothstep(.16,.52,fwidth(coord));
    float fiber=sin(6.283185*coord+1.5*sin(2.47*coord)+1.3*uv.y);
    float wave=sin(uv.x*21.+1.2*sin(uv.y*7.));
    float offset=breakup*(.19*wave+.06*aa*fiber);
    vec3 softAxis=normalize(t+n*(softShift+.47*offset));
    vec3 sharpAxis=normalize(t+n*(sharpShift+offset+.18*sin(uv.y*14.+.4*wave)));
    float w=mix(.72,1.45,getRoughness(roughness_tex,inputs.sparse_coord));
    float k=radians(keyAngle);
    vec3 key=normalize(vec3(cos(k),.58,sin(k)));
    vec3 l=transpose(environment_matrix)*key;
    vec3 hv=l+v, h=hv*inversesqrt(max(dot(hv,hv),.0001));
    float nh=max(dot(n,h),0.);
    float facing=smoothstep(-.04,.46,dot(n,l))*smoothstep(0.,.24,dot(n,v));
    vec3 glint=softTint*softGain*strandLobe(softAxis,h,softWidth*w)*nh*nh+
        sharpTint*sharpGain*strandLobe(sharpAxis,h,sharpWidth*w)*(1.-breakup*(.20+.16*aa*fiber));
    float visibility=getShadowFactor();
    albedoOutput(getBaseColor(basecolor_tex,inputs.sparse_coord));
    diffuseShadingOutput(visibility*(.16*vec3(.93,.78,1.)+.77*envIrradiance(n)));
    specularShadingOutput(visibility*nh*nh*facing*glint*environment_exposure);
}
