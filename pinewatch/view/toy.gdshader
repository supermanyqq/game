shader_type spatial;
render_mode specular_disabled;
varying vec3 ws;
void vertex() {
	ws=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	float edge=pow(max(0.,1.-max(dot(NORMAL,VIEW),0.)),3.0);
	vec3 albedo=COLOR.rgb;
	ALBEDO=albedo;
	ROUGHNESS=0.86;
	float h=clamp(ws.y*0.65,0.,1.);
	EMISSION=albedo*(vec3(.215,.19,.281)+.063*h)+vec3(.22,.25,.235)*edge*(0.40+0.60*albedo);
}
void light() {
	float ndl=dot(NORMAL,LIGHT);
	float t=clamp((ndl+.23)*.82,0.,1.);
	vec3 hue=mix(vec3(.57,.64,.93),vec3(1.,.987,.89),smoothstep(-.1,.53,ndl));
	DIFFUSE_LIGHT+=ALBEDO*hue*(.13+t*.76)*ATTENUATION*LIGHT_COLOR/PI;
	float spark=pow(max(0.,dot(normalize(LIGHT+VIEW),NORMAL)),21.);
	DIFFUSE_LIGHT+=vec3(.135,.11,.072)*spark*ATTENUATION;
}
