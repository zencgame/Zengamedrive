shader_type spatial;
render_mode cull_disabled;
uniform mat4 to_body;
uniform vec4 tint : source_color;
uniform float metal;
varying vec3 p;
void vertex(){
 p=(to_body*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 // Raked screen, open side windows and a cut at the belt line.
 if(p.y>1.39 || (p.y>0.955 && p.z> -1.04+(p.y-.955)*1.55)) discard;
 ALBEDO=tint.rgb;
 METALLIC=metal;
 ROUGHNESS=metal>.5 ? .19 : .58;
}
