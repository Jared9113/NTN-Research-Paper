function S = rr_schedule_ms(cfg, scn, geo, s, cat_rep, cat_dec, dec)
% Scheduler on the 1 ms slot grid (item R3). Same rules as rr_schedule / rr_harq
% (paging first, then the tie-break; Nrep all-or-nothing inside one 0.1 s frame;
% at most cfg.nslots control slots per frame; unused slots do not carry over),
% but a message can start in the first usable 1 ms slot after its arrival instead
% of waiting for the next 0.1 s boundary. Channel state, category and hold
% decision are those of the 0.1 s frame the slot lies in.
%   cfg.slot_pos : offsets (slots) in the frame where control may be sent.
%                  0:99 = any slot, limited only by the budget.
%   dec          : HARQ only, ok = dec(message, round, frame)
% One message is sent at a time, on consecutive usable slots.
% HARQ: one slot per round; a failed round is ready again right after its slot,
% or after the two-way propagation delay 2d/c if s.rtt is true.
M = scn.M; T = geo.T; F = round(cfg.dt/cfg.Tslot); pos = cfg.slot_pos(:)'; nP = numel(pos);
isH = strcmp(s.kind,'HARQ'); hold_on = ~isH && s.hold_s > 0;
ord = rr_order(cfg, scn);
ue = scn.ue(ord); pag = scn.type(ord) == 1; ut = scn.utrem(ord); um = scn.umix(ord);
at = ceil(scn.torig(ord)/cfg.Tslot - 1e-6);          % first slot (absolute index from 0) at/after arrival
ready = at; a0 = floor(at/F) + 1;                    % frame of that slot
step = nan(M,1); nrep = zeros(M,1); off = zeros(M,1); eoff = zeros(M,1); held = false(M,1);
rounds = zeros(M,1); ok = false(M,1); dn = false(M,1);
if hold_on, H = rr_hold(cfg, geo, s, cat_dec); end
if isH && s.rtt
    P = scn.UE_pos; d = sqrt((geo.sat(:,1)-P(:,1)').^2 + (geo.sat(:,2)-P(:,2)').^2 + (geo.sat(:,3)-P(:,3)').^2);
    rt = ceil(2*d/cfg.c/cfg.Tslot);
else, rt = zeros(T, size(scn.UE_pos,1)); end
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
    lin = t + (ue(pend)-1)*T;
    lk = geo.link(lin); p = pend(lk); lin = lin(lk);
    if hold_on && ~isempty(p), h = H(lin); held(p(h)) = true; p = p(~h); lin = lin(~h); end
    if ~isempty(p)
        if isH, n = ones(numel(p),1); else, n = rr_nrep(cfg, geo, s, cat_rep, lin, p, pag, um, ut); end
        f0 = (t-1)*F; av = cfg.nslots; j = 1;
        while av > 0 && j <= nP
            live = ~dn(p) & n <= av & j+n-1 <= nP;
            k = find(live & ready(p) <= f0 + pos(j), 1);          % first in service order
            if isempty(k)
                nx = min(ready(p(live))); if isempty(nx), break; end
                j = j + find(pos(j+1:end) >= nx - f0, 1); if isempty(j), break; end
                continue;
            end
            m = p(k); step(m) = t; off(m) = pos(j); eoff(m) = pos(j+n(k)-1) + 1;
            av = av - n(k); j = j + n(k);
            if isH
                rounds(m) = rounds(m)+1; ok(m) = dec(ord(m), rounds(m), t); dn(m) = ok(m);
                ready(m) = f0 + eoff(m) + rt(t,ue(m)); nrep(m) = 1;
            else, nrep(m) = n(k); dn(m) = true; end
        end
        pend = pend(~dn(pend));
    end
    t = t + 1;
end
S.step(ord,1) = step; S.nrep(ord,1) = nrep; S.off(ord,1) = off; S.eoff(ord,1) = eoff; S.held(ord,1) = held;
S.a0(ord,1) = a0; S.at(ord,1) = at;
if isH, S.rounds(ord,1) = rounds; S.ok(ord,1) = ok; end
end
