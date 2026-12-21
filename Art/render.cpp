// Orthographic miniature renderer. Objects are transformed ellipsoids or filleted cuboids.
#include <algorithm>
#include <cmath>
#include <thread>
#include <vector>
#include <atomic>
#include <iostream>
using namespace std;
using V = float __attribute__((ext_vector_type(3)));
float dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;}
V unit(V a){return a/sqrtf(dot(a,a));}
V lo(V a,V b){return __builtin_elementwise_min(a,b);}
V hi(V a,V b){return __builtin_elementwise_max(a,b);}
V av(V a){return __builtin_elementwise_abs(a);}
float mx(V v){return max({v.x,v.y,v.z});}
float mn(V v){return min({v.x,v.y,v.z});}
float rad(float a){return a*.01745329252f;}
V rot(V a,V b){
 for(int i=0;i<3;i++){
  float cs=cosf(rad(b[i])),s=sinf(rad(b[i]));
  int j=(i+1)%3,k=(i+2)%3;float t=a[j];
  a[j]=cs*t-s*a[k];a[k]=s*t+cs*a[k];
 }return a;
}
struct Item{
 V pos,s,col,ex,ey,ez,extent;float rr;
 V local(V a)const{return {dot(a,ex),dot(a,ey),dot(a,ez)};}
 V normal(V a)const{
 V p=local(a-pos);
 V n=rr<0?p/(s*s):p-hi(-s+rr,lo(p,s-rr));
 return unit(ex*n.x+ey*n.y+ez*n.z);
 }
 float hit(V o,V d,float t)const{
 V p=local(o-pos),u=local(d);
 if(rr<0){
  p/=s;u/=s;float a=dot(u,u),b=-dot(p,u),det=b*b-a*(dot(p,p)-1);
  if(det>0){float h=(b-sqrtf(det))/a;if(h>.00002f)return min(t,h);}
 }else{
 V one={1,1,1}; V inv=one/(u+1e-12f),a=(-s-p)*inv,b=(s-p)*inv;
 float h=mx(lo(a,b)),end=min(t,mn(hi(a,b)));
 if(h<=0||h>=end)return t;
 for(int i=0;i<12&&h<end;i++){
 V q=hi(av(p+u*h)-s+rr,V{0,0,0});float f=sqrtf(dot(q,q))-rr;
 if(f<.00015f)return h;h+=f;
 }
 }return t;
 }
};
vector<Item> items;
struct Node{V low,high;int a,b,i,j;};
vector<Node> tree;
int build(int i,int j){
 Node n={V{999,999,999},V{-999,-999,-999},0,0,i,j};
 for(int a=i;a<j;a++){n.low=lo(n.low,items[a].pos-items[a].extent);n.high=hi(n.high,items[a].pos+items[a].extent);}
 if(j-i>3){
 V s=n.high-n.low;int axis=s.x>s.y?0:1;if(s.z>s[axis])axis=2;
 int m=(i+j)/2;nth_element(items.begin()+i,items.begin()+m,items.begin()+j,[axis](const Item&a,const Item&b){return a.pos[axis]<b.pos[axis];});
 n.a=build(i,m);n.b=build(m,j);
 }
 tree.push_back(n);return int(tree.size())-1;
}
int trace(V p,V d,float &t,bool any=false){
 int stack[64],sz=1;stack[0]=int(tree.size())-1;
 V inv=V{1,1,1}/(d+1e-15f);int id=-1;
 while(sz){
 auto &n=tree[stack[--sz]];V a=(n.low-p)*inv,b=(n.high-p)*inv;
 if(mx(lo(a,b))>=t||mn(hi(a,b))<=max(0.f,mx(lo(a,b))))continue;
 if(n.a||n.b){stack[sz++]=n.a;stack[sz++]=n.b;continue;}
 for(int i=n.i;i<n.j;i++){
 auto u=items[i].hit(p,d,t);if(u<t){t=u;id=i;if(any)return id;}
 }
 }return id;
}
thread_local unsigned int state=38919;
float rnd(){state^=state<<13;state^=state>>17;state^=state<<5;return (state&16777215)*.0000000596046448f;}
V randvec(){V v;do{v={rnd()*2-1,rnd()*2-1,rnd()*2-1};}while(dot(v,v)>1);return v;}
int main(){
 int w,h,samples;float span,angle,center;
 cin>>w>>h>>span>>angle>>center>>samples;
 float x,y,z,a,b,c,rr,rx,ry,rz;int col;
 while(cin>>x>>y>>z>>a>>b>>c>>rr>>rx>>ry>>rz>>col){
 V rgb={float(col>>16),float((col>>8)&255),float(col&255)},rotations={rx,ry,rz};
 V X=rot(V{1,0,0},rotations),Y=rot(V{0,1,0},rotations),Z=rot(V{0,0,1},rotations);
 items.push_back({{x,y,z},{a,b,c},rgb,X,Y,Z,av(X)*a+av(Y)*b+av(Z)*c,rr});
 }
 build(0,int(items.size()));float si=sinf(rad(angle)),co=cosf(rad(angle));
 V d={0,co,-si},up={0,si,co},light=unit(V{-.48f,-.52f,.96f});
 vector<unsigned char> out(w*h*4);atomic<int> line=0;vector<thread> pool;
 for(int i=0;i<9;i++)pool.emplace_back([&]{
 while(true){
 int y=line++;if(y>=h)return;
 state=y*313373+79861;
 for(int x=0;x<w;x++){
 V sum={0,0,0};int n=0;
 for(int k=0;k<samples;k++){
 V o=V{(x+rnd()-w*.5f)*span/w,0,0}+up*((h*.5f-y-rnd())*span/w+center)-d*50;
 float t=100;int id=trace(o,d,t);if(id<0)continue;
 auto &obj=items[id];V p=o+d*t,N=obj.normal(p);
 p+=N*.0012f;
 V L=unit(light+randvec()*.32f);float T=8;
 float dif=max(0.f,dot(N,L));
 if(dif>0&&trace(p,L,T,true)>=0)dif*=.07;
 V A=unit(N+unit(randvec()));T=1.25f;
 trace(p,A,T);float ao=.66f+.34f*sqrtf(T/1.25f);
 float sp=powf(max(0.f,dot(N,unit(L-d))),28.f)*dif;
 V v=obj.col*(V{.68,.72,.79}+.055f*N.z+V{.433,.375,.29}*dif)+V{14,16,19}*(1-dif)+sp*24.f;
 sum+=v*ao;n++;
 }
 if(n){
 V v=sum/float(n);int j=(y*w+x)*4;
 for(int m=0;m<3;m++)out[j+m]=unsigned(clamp(v[m],0.f,255.f));
 out[j+3]=n*255/samples;
 }
 }
 }
 });
 for(auto &p:pool)p.join();cout.write((char*)out.data(),out.size());
}
