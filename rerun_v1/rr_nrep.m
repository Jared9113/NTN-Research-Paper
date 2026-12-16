function n = rr_nrep(cfg, geo, s, cat_rep, lin, p, pag, um, ut)
% Repetition count of messages p at linear (frame, UE) indices lin.
switch s.kind
    case 'FRS',  n = s.N*ones(numel(p),1);
    case 'MIX',  n = s.N + (um(p) < s.q);
    case 'THR',  n = s.N + (cat_rep(lin) > 1);
    case 'ZONE', z = 1 + sum(geo.elev(lin) > cfg.zone_elev, 2); n = cfg.zone_N(z); n = n(:);
    case 'DAARS'
        D = s.daars; boost = [0 D.d1 D.d2 D.d3];
        b = boost(cat_rep(lin)); tr = geo.Trem(lin);
        if s.trem_err > 0, tr = max(0, tr + (2*ut(p)-1)*s.trem_err); end
        n = min(1 + b(:) + D.prio*pag(p) + D.win*(tr < D.Twin), D.Nmax);
end
end
