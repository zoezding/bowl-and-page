// The light on the table: a window by day, and at night a lamp that follows the pointer.
// It is one see-through picture over the whole page, drawn by the graphics card.

/** Has the visitor turned motion off in their system? */
export const calm = () => matchMedia("(prefers-reduced-motion: reduce)").matches;

const corners = "attribute vec2 a;void main(){gl_Position=vec4(a,0.,1.);}";

const colours = `precision highp float;
uniform vec2 R;uniform float t,h,n,v,o;uniform vec2 m;uniform vec4 V,Q;
float hash(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float leaf(vec2 p,float a,float l,float w,float s){float c=cos(a),n=sin(a);p=vec2(c*p.x+n*p.y,-n*p.x+c*p.y);p.x-=l;float f=w*(1.-p.x*p.x/(l*l))-abs(p.y);return smoothstep(-s,s,f);}
void main(){
vec2 p=gl_FragCoord.xy;p.y=R.y-p.y;
// which point of the table is seen here
float ay=(p.y-Q.y)/V.z,Y=ay*V.w/(V.w*V.y+ay*V.x),sc=V.w/(V.w-Y*V.x);p=vec2(Q.x+(p.x-Q.x-V.z*Q.w)/(V.z*sc)+Q.w,Q.z+Y);
vec2 q=(p-.5*R)/n;
float s=clamp((h-6.)/13.,0.,1.),alt=sin(3.1416*s);
float day=smoothstep(5.6,7.,h)*(1.-smoothstep(18.6,20.2,h));
float lean=mix(1.05,-1.05,s),len=mix(1.35,.95,alt);
vec2 c=vec2(mix(-.34,.3,s),mix(.06,-.04,alt));
vec2 w=q-c;w.x+=lean*w.y*.62;w.y/=len*v;w.x/=mix(1.,1.12,alt);
vec2 y=vec2(w.x,w.y*v+(v-1.)*.47);
float soft=.010+.030*clamp(w.y+.5,0.,1.);
vec2 e=vec2(.62,.47);
float box=smoothstep(-soft,soft,e.x-abs(w.x))*smoothstep(-soft,soft,e.y-abs(w.y));
vec2 g=abs(vec2(mod(w.x+e.x,e.x*2./3.),mod(w.y+e.y,e.y)));
g=min(g,vec2(e.x*2./3.,e.y)-g);
box*=smoothstep(.014-soft*.6,.014+soft,g.x)*smoothstep(.014-soft*.6,.014+soft,g.y);
float lv=0.;
for(int i=0;i<13;i++){
float f=float(i),u=f/12.;
float sw=sin(t*.9+f*.8)*.018+sin(t*.37+f)*.012;
vec2 b=vec2(-.52+u*.62+.05*sin(f*2.1),-.44+u*u*.46+.03*cos(f*3.7));
float an=mix(.2,1.5,fract(f*.618))+sw*4.+(mod(f,2.)<.5?-1.3:.35);
lv=max(lv,leaf(y-b-vec2(sw,sw*.5),an,.085+.03*fract(f*.37),.034+.010*fract(f*.71),soft*.9+.008));
}
float sun=box*(1.-lv*.92);
vec3 lit=mix(vec3(1.,.985,.925),vec3(1.,1.,.99),alt);lit=mix(lit,vec3(1.,.88,.72),smoothstep(.72,.96,s));
vec3 dim=mix(vec3(.86,.885,.93),vec3(.90,.915,.935),alt);dim=mix(dim,vec3(.86,.80,.84),smoothstep(.70,.96,s));
vec3 col=mix(dim,lit,sun);
float d=length((q-m)*vec2(1.,1.12));
float pool=pow(clamp(1.-d/(.92+.34*(v-1.)),0.,1.),1.15);pool=min(1.,pool*1.65);
col=mix(mix(vec3(.80,.785,.86),vec3(1.,.94,.80),pool),col,day);
float gr=noise(p*vec2(.55,.9))*.5+noise(p*vec2(1.7,1.3)+9.)*.5;
col*=1.-(1.-gr)*mix(.05,.03,alt*day);
col=min(col,1.);if(o<.5){gl_FragColor=vec4(col,1.);return;}
// on a phone it is a see-through grey, not a blend, which costs less
col=mix(vec3(dot(col,vec3(.3,.55,.15))),col,.62);float a=1.-min(col.r,min(col.g,col.b));
gl_FragColor=vec4(col-(1.-a),a);
}`;

type Four = [number, number, number, number];

/** Takes hours as 6 to 30, so 26 is two at night. */
export class Light {
  private readonly canvas = document.createElement("canvas");
  private readonly gl: WebGLRenderingContext;
  private readonly places: Record<string, WebGLUniformLocation | null> = {};
  private width = 0;
  private height = 0;
  private unit = 1;
  private hour = { at: 8, to: 8 };
  private lamp = { x: 0, y: 0, toX: 0, toY: 0 };
  private view: Four = [0, 1, 1, 1500];
  private middle: Four = [0, 0, 0, 0];
  private leaves = 3;
  private isSet = false;
  private isSeen = false;
  private frame = 0;
  private last = 0;
  private drawnAt = 0;
  private drawnHour = -1;

  /** Null when the browser can't draw it. The page works without. */
  static over(host: HTMLElement, sways: boolean) {
    try {
      return new Light(host, sways);
    } catch {
      return null;
    }
  }

  private constructor(
    host: HTMLElement,
    /** On a phone the leaves don't move, and the picture is a plain grey, which costs less. */
    private readonly sways: boolean,
  ) {
    const gl = this.canvas.getContext("webgl", { antialias: false, preserveDrawingBuffer: true });
    if (!gl) throw new Error("no WebGL");
    this.gl = gl;

    const program = gl.createProgram();
    for (const [kind, source] of [
      [gl.VERTEX_SHADER, corners],
      [gl.FRAGMENT_SHADER, colours],
    ] as const) {
      const shader = gl.createShader(kind)!;
      gl.shaderSource(shader, source);
      gl.compileShader(shader);
      gl.attachShader(program, shader);
    }
    gl.bindAttribLocation(program, 0, "a");
    gl.linkProgram(program);
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error("no light");
    gl.useProgram(program);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0);
    gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
    for (const name of ["R", "t", "h", "m", "n", "v", "o", "V", "Q"]) {
      this.places[name] = gl.getUniformLocation(program, name);
    }

    this.canvas.ariaHidden = "true";
    if (sways) this.canvas.style.mixBlendMode = "multiply";
    host.append(this.canvas);
  }

  resize(width: number, height: number) {
    this.width = this.canvas.width = width;
    this.height = this.canvas.height = height;
    this.unit = height > width ? width : Math.min(height, width * 0.75);
    this.paint();
  }

  /** It only moves while someone can see it. */
  see(isSeen: boolean) {
    this.isSeen = isSeen;
    if (isSeen) this.wake();
  }

  /** Moves on to this hour. The first one shows at once. */
  moveTo(hour: number) {
    this.hour.to = hour;
    if (!this.isSet) {
      this.isSet = true;
      this.hour.at = hour;
      this.paint();
    }
    this.wake();
  }

  /** Shows this hour with the next picture. */
  jumpTo(hour: number) {
    this.isSet = true;
    this.hour.at = this.hour.to = hour;
  }

  /** The lamp goes to this point. By day there is no lamp. */
  follow(x: number, y: number) {
    this.lamp.toX = (x - this.width / 2) / this.unit;
    this.lamp.toY = (y - this.height / 2) / this.unit;
    if (this.hour.to > 18.6) this.wake();
  }

  /** The light lies on the table, so it has to know how the table is seen. */
  lieOn(view: Four, middle: Four) {
    const now = [...view, ...middle];
    const before = [...this.view, ...this.middle];
    const isSame = now.every((value, i) => Math.abs(value - before[i]!) < 1e-4);
    if (isSame && !this.frame && this.hour.at === this.drawnHour) return;
    this.view = view;
    this.middle = middle;
    this.drawnAt = performance.now();
    this.drawnHour = this.hour.at;
    this.paint();
  }

  end() {
    cancelAnimationFrame(this.frame);
    this.isSeen = false;
    this.gl.getExtension("WEBGL_lose_context")?.loseContext();
    this.canvas.remove();
  }

  private wake() {
    if (calm()) {
      this.hour.at = this.hour.to;
      this.lamp.x = this.lamp.toX;
      this.lamp.y = this.lamp.toY;
      this.paint();
    } else if (!this.frame && this.isSeen) {
      this.last = performance.now();
      this.frame = requestAnimationFrame(this.tick);
    }
  }

  private readonly tick = (now: number) => {
    this.frame = 0;
    if (!this.isSeen) return;
    const { hour, lamp } = this;
    const seconds = Math.min(0.1, (now - this.last) / 1000);
    this.last = now;
    const step = 1 - Math.exp(-seconds * 5.5);
    hour.at += (hour.to - hour.at) * step;
    lamp.x += (lamp.toX - lamp.x) * step * 1.4;
    lamp.y += (lamp.toY - lamp.y) * step * 1.4;

    const isMoving =
      Math.abs(hour.to - hour.at) > 0.02 ||
      Math.abs(lamp.toX - lamp.x) + Math.abs(lamp.toY - lamp.y) > 0.004;
    if (!isMoving) hour.at = hour.to;
    const isSwaying = this.sways && hour.to < 20.2;
    if (isSwaying) this.leaves += seconds;
    // Leaves move slowly, so 30 pictures a second are enough for them.
    if (isMoving || now - this.drawnAt > 33) {
      this.drawnAt = now;
      this.paint();
    }
    if (isMoving || isSwaying) this.frame = requestAnimationFrame(this.tick);
  };

  private paint() {
    const { gl, places, width, height } = this;
    if (!width) return;
    gl.viewport(0, 0, width, height);
    gl.uniform2f(places.R!, width, height);
    gl.uniform1f(places.t!, this.leaves);
    gl.uniform1f(places.h!, this.hour.at);
    gl.uniform2f(places.m!, this.lamp.x, this.lamp.y);
    gl.uniform1f(places.n!, this.unit);
    gl.uniform1f(places.v!, height > width ? 1.7 : 1);
    gl.uniform1f(places.o!, this.sways ? 0 : 1);
    gl.uniform4f(places.V!, ...this.view);
    gl.uniform4f(places.Q!, ...this.middle);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  }
}
