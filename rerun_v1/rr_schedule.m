function S = rr_schedule(cfg, scn, geo, s, cat_rep, cat_dec)
% Single-attempt slot scheduler, shared by FRS, MIX, THR, ZONE and DAARS.
% Priority (paging first), then arrival time; Nrep is all-or-nothing; a message
% that does not fit waits while later ones may fill the rest of the step
% (same as the originals; for a constant Nrep this equals FRS's "break").
%   cat_rep : T x N category used for the repetition count
%   cat_dec : T x N category used only for the hold decision
% Output (per message): step (NaN if never scheduled), nrep, off (slots used in
% the step before this message), held.
M = scn.M; T = geo.T;
% work in priority-rank order
ord = rr_order(cfg, scn);
ue = scn.ue(ord); pag = scn.type(ord) == 1; torig = scn.torig(ord);
ut = scn.utrem(ord); um = scn.umix(ord);
a0 = rr_first_step(torig, geo.tgrid);                % first step at/after arrival
step = nan(M,1); nrep = zeros(M,1); off = zeros(M,1); held = false(M,1);
[as, ai] = sort(a0); ia = 1; pend = zeros(0,1); t = 1;

hold_on = s.hold_s > 0;
if hold_on
    H = rr_hold(cfg, geo, s, cat_dec);               % hold decision per (t,u)
end

while t <= T
    if isempty(pend)
        if ia > M, break; end
        if as(ia) > t, t = as(ia); end
        if t > T, break; end
    end
    i0 = ia;
    while ia <= M && as(ia) <= t, ia = ia+1; end
    if ia > i0, pend = sort([pend; ai(i0:ia-1)]); end
    lin = t + (ue(pend)-1)*T;
    lk = geo.link(lin); p = pend(lk); lin = lin(lk);
    if hold_on && ~isempty(p)
        h = H(lin); held(p(h)) = true; p = p(~h); lin = lin(~h);
    end
    if ~isempty(p)
        n = rr_nrep(cfg, geo, s, cat_rep, lin, p, pag, um, ut);
        av = cfg.nslots; k = 1; np = numel(p); done = false;
        while av > 0 && k <= np
            if n(k) <= av
                m = p(k); step(m) = t; nrep(m) = n(k); off(m) = cfg.nslots - av;
                av = av - n(k); k = k+1; done = true;
            else
                j = find(n(k+1:end) <= av, 1);        % next one that still fits
                if isempty(j), break; end
                k = k + j;
            end
        end
        if done, pend = pend(isnan(step(pend))); end
    end
    t = t + 1;
end
S.step(ord,1) = step; S.nrep(ord,1) = nrep; S.off(ord,1) = off; S.held(ord,1) = held; S.a0(ord,1) = a0;
end
