function geo = rr_geometry(cfg, UE_pos)
% Vectorised satellite state, elevation, link and Doppler. Same equations as
% generate_satellite_trajectory, compute_elevation_deg, compute_path_loss and
% calculate_doppler (checked against them in tests/test_equivalence.m).
T = round(cfg.dur/cfg.dt); N = size(UE_pos,1);
ro = cfg.Re + cfg.alt; om = 2*pi/cfg.period;
th = om*((0:T-1)'*cfg.dt) + pi/2 - om*(T*cfg.dt)/2;
ci = cosd(cfg.incl); si = sind(cfg.incl);
sat = [ro*cos(th), ro*sin(th)*ci, ro*sin(th)*si];
vel = [-ro*om*sin(th), ro*om*cos(th)*ci, ro*om*cos(th)*si];
geo.T = T; geo.tgrid = (0:T-1)'*cfg.dt; geo.sat = sat; geo.vel = vel;
[fD, d, el] = rr_doppler(cfg, sat, vel, UE_pos);
geo.elev = el;
geo.vis  = el > cfg.elmin;
geo.link = geo.vis & 20*log10(4*pi*d*cfg.fc/cfg.c) <= cfg.PLth;
geo.fref = rr_doppler(cfg, sat, vel, [0 0 cfg.Re]);
geo.fD = fD;
geo.fres = fD - geo.fref;                      % T x N residual Doppler (Hz)
sa = zeros(T,N);                               % visible steps after t
for t = T-1:-1:1
    sa(t,:) = (sa(t+1,:)+1).*geo.vis(t+1,:);
end
geo.Trem = sa*cfg.dt;
end
