function check_doppler_range()
% Peak raw and residual Doppler of the UE nearest the area centre, for the
% two geometries in the project. Uses the original helper functions.
%   sim : beam centre at (0,0,Re), as in the simulators (peak elevation ~77 deg)
%   fig : beam centre at the sub-satellite point, as in LEO_NTN_system_model.m
% Values are computed for 2000 seeded UE layouts (50 UEs, 100 km square).
here = fileparts(mfilename('fullpath')); addpath(fullfile(here,'..','..'));
fc=2e9; c=3e8; Re=6371e3; alt=1200e3; inc=87.9; Tp=108*60; nL=2000;
om=2*pi/Tp; r=Re+alt;
for dur=[600 862.1]
  t=(-dur/2:0.1:dur/2)'; th=pi/2+om*t;
  S=r*[cos(th), sin(th)*cosd(inc), sin(th)*sind(inc)];
  V=r*om*[-sin(th), cos(th)*cosd(inc), cos(th)*sind(inc)];
  f=@(P) arr(fc,c,V,S,P);
  % agreement of the vectorised form with calculate_doppler.m
  P0=[1e4 2e4 sqrt(Re^2-5e8)]; k=[1 round(numel(t)/3) numel(t)]; e=0; F=f(P0);
  for q=k, e=max(e,abs(F(q)-calculate_doppler(fc,c,V(q,:),S(q,:)-P0))); end
  for g=1:2
    if g==1, ref=[0 0 Re]; else, ref=Re*[0 cosd(inc) sind(inc)]; end
    up=ref/Re; ea=cross([1 0 0],up); ea=ea/norm(ea); eb=cross(up,ea);
    F0=f(ref); raw=zeros(nL,1); res=raw; dist=raw; tp=raw; rs=RandStream('mt19937ar','Seed',1);
    allres=0;
    for L=1:nL
      xy=(rand(rs,50,2)-0.5)*100e3; [d,i]=min(sum(xy.^2,2)); d=sqrt(d);
      P=xy(i,1)*ea+xy(i,2)*eb; P=P+sqrt(Re^2-d^2)*up;
      FU=f(P); raw(L)=max(abs(FU)); [res(L),j]=max(abs(FU-F0)); dist(L)=d/1e3; tp(L)=t(j);
    end
    for sx=[-1 1], for sy=[-1 1], d2=2*(50e3)^2; P=sx*50e3*ea+sy*50e3*eb+sqrt(Re^2-d2)*up; allres=max(allres,max(abs(f(P)-F0))); end, end
    nm={'sim','fig'}; s=sort(res); p=@(x) s(max(1,round(x*nL)))/1e3;
    fprintf(['%s %6.1f s: raw max %.2f kHz (range %.2f-%.2f), ref raw %.2f | nearest-UE residual kHz ', ...
      'median %.3f p5 %.3f p95 %.3f max %.3f | share <0.3 kHz %.1f%% | distance median %.1f km | peak at |t| median %.1f s | corner UE %.2f kHz | err %.1e Hz\n'], ...
      nm{g},dur,max(raw)/1e3,min(raw)/1e3,max(raw)/1e3,max(abs(F0))/1e3,p(.5),p(.05),p(.95),s(end)/1e3, ...
      100*mean(res<300),median(dist),median(abs(tp)),allres/1e3,e);
  end
end
end
function F=arr(fc,c,V,S,P)
R=S-P; F=fc*sum(V.*R,2)./sqrt(sum(R.^2,2))/c;
end
