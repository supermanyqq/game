shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
uniform float opacity=0.51;
void fragment(){
	float d=dot(UV*2.-1.,UV*2.-1.);
	ALBEDO=vec3(.116,.044,.115);
	ALPHA=opacity*(1.-smoothstep(.04,1.,d))*(1.-d*.62);
}
