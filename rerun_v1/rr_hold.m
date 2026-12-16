function H = rr_hold(cfg, geo, s, cat_dec)
% Hold decision per (frame, UE): the category is Severe/Critical now and a linked
% Clean/Moderate moment follows within hold_s.
T = geo.T; good = geo.link & cat_dec <= 2;
stg = inf(T+1, size(good,2));
for k = T:-1:1
    stg(k,:) = stg(k+1,:) + 1;
    stg(k, good(k,:)) = 0;
end
H = cat_dec >= 3 & stg(1:T,:)*cfg.dt <= s.hold_s;
end
