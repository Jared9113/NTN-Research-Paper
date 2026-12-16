function S = rr_harq(cfg, scn, geo, ph, fdec)
% HARQ baseline: one slot per round, retry until success (no RTT, no cap),
% as in simulate_HARQ_run.m. Round a reads fade X(m,a) and uniform uh(m,a).
M = scn.M; T = geo.T;
ord = rr_order(cfg, scn);
ue = scn.ue(ord); a0 = rr_first_step(scn.torig(ord), geo.tgrid);
g = zeros(M, size(scn.X,2)); if ph.fading_on, g = rr_fade_dB(scn.X(ord,:), ph.K_dB); end
uu = scn.uh(ord,:);
step = nan(M,1); off = zeros(M,1); rounds = zeros(M,1); ok = false(M,1);
[as, ai] = sort(a0); ia = 1; pend = zeros(0,1); t = 1;
while t <= T
    if isempty(pend)
        if ia > M, break; end
        if as(ia) > t, t = as(ia); end
        if t > T, break; end
    end
    i0 = ia;
    while ia <= M && as(ia) <= t, ia = ia+1; end
    if ia > i0, pend = sort([pend; ai(i0:ia-1)]); end
    p = pend(geo.link(t + (ue(pend)-1)*T));
    p = p(1:min(end, cfg.nslots));
    if ~isempty(p)
        a = rounds(p) + 1;
        if any(a > size(g,2)), error('rr_harq:Amax','HARQ round exceeds pre-drawn attempts'); end
        idx = p + (a-1)*M;
        PER = min(1, ph.PER_scale*rr_per(fdec(t + (ue(p)-1)*T), ph.EbN0_dB + g(idx), ph.df, ph.L_bits));
        s = uu(idx) < 1 - PER;
        rounds(p) = a; step(p) = t; off(p) = (0:numel(p)-1)'; ok(p) = s;
        if any(s), pend = pend(~ok(pend)); end
    end
    t = t + 1;
end
S.step(ord,1) = step; S.nrep(ord,1) = double(rounds > 0); S.off(ord,1) = off; S.rounds(ord,1) = rounds;
S.ok(ord,1) = ok; S.held = false(M,1); S.a0(ord,1) = a0;
end
