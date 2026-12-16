function [m, S] = rr_run_scheme(cfg, scn, geo, s)
% Schedule + decode one scheme on one scenario; returns the metric vector
% (names in rr_metric_names) and the per-message record S.
ph = cfg.phy; f = fieldnames(s.phy);
for i = 1:numel(f), ph.(f{i}) = s.phy.(f{i}); end
if isempty(s.daars), s.daars = cfg.daars; end
if isempty(s.bounds_kHz), s.bounds_kHz = cfg.bounds_kHz; end
if ~isempty(s.tie), cfg.tie = s.tie; end

% --- what the scheduler believes about the residual Doppler
fest = geo.fres;
if s.pos_sigma > 0
    k = [];
    if isfield(scn,'fest'), k = find([scn.fest.sigma] == s.pos_sigma & strcmp({scn.fest.mode}, s.pos_mode)); end
    if isempty(k), fest = rr_perturbed_residual(cfg, scn, geo, s.pos_sigma, s.pos_mode); else, fest = scn.fest(k).f; end
end
cat_rep = rr_cat(fest, s.bounds_kHz);
cat_dec = cat_rep;
if s.hold_s > 0 && s.hold_sigma > 0
    if isfield(scn,'hold_noise'), z = scn.hold_noise;  % test hook
    else, z = randn(rr_stream('holdnoise', scn.base, scn.r), geo.T, cfg.N_UE); end
    cat_dec = rr_cat(fest + s.hold_sigma*z, s.bounds_kHz);
end
% --- what the decoder sees
fdec = geo.fres;
if s.precomp, fdec = geo.fres - fest; end           % true minus estimated residual
if ~ph.doppler_on, fdec = zeros(size(fdec)); end

ms = strcmp(cfg.grid,'1ms');
if strcmp(s.kind,'HARQ')
    if ms, S = rr_schedule_ms(cfg, scn, geo, s, [], [], @(i,a,t) harq_round(cfg, scn, geo, ph, fdec, i, a, t));
    else, S = rr_harq(cfg, scn, geo, ph, fdec); end
    slots = S.rounds; reps = S.rounds;
else
    if ms, S = rr_schedule_ms(cfg, scn, geo, s, cat_rep, cat_dec, []);
    else, S = rr_schedule(cfg, scn, geo, s, cat_rep, cat_dec); end
    k = find(~isnan(S.step)); S.ok = false(scn.M,1); S.PER = nan(scn.M,1);
    fd = fdec(S.step(k) + (scn.ue(k)-1)*geo.T);
    R = cfg.Nrep_cap;
    if ~ph.fading_on, g = zeros(numel(k), R);
    elseif ph.indep_fade, g = rr_fade_dB([scn.X(k,1), scn.Xrep(k,:)], ph.K_dB);
    else, g = repmat(rr_fade_dB(scn.X(k,1), ph.K_dB), 1, R); end
    PER = min(1, ph.PER_scale*rr_per(repmat(fd,1,R), ph.EbN0_dB + g, ph.df, ph.L_bits));
    S.PER(k) = PER(:,1);
    S.ok(k) = any(scn.u(k,:) < 1-PER & (1:R) <= S.nrep(k), 2);
    slots = S.nrep; reps = S.nrep;
end
% --- delays of successful messages (s)
k = S.ok; tg = geo.tgrid(S.step(k)); to = scn.torig(k);
S.d_old = nan(scn.M,1); S.d_ms = S.d_old; S.d_net = S.d_old;
S.d_old(k) = tg(:) - to;                                           % start of the 0.1 s step
S.d_ms(k)  = S.d_old(k) + (S.off(k) + S.nrep(k))*cfg.Tslot;        % end of the last repetition
w = geo.tgrid(S.a0(k));
S.d_net(k) = S.d_ms(k) - (w(:) - to);                              % net of wait for next boundary
if ms   % 1 ms grid: wait until the first repetition / until the end of the last / net of the sub-slot wait
    S.d_old(k) = tg(:) + S.off(k)*cfg.Tslot - to;
    S.d_ms(k)  = tg(:) + S.eoff(k)*cfg.Tslot - to;
    S.d_net(k) = S.d_ms(k) - (S.at(k)*cfg.Tslot - to);
end
pag = scn.type == 1; n = scn.M;
q = @(x) pctl(x(k), [50 95]);
a = q(S.d_old); b = q(S.d_ms); c = q(S.d_net);
m = [mean(S.ok), mean(S.ok(pag)), mean(S.ok(~pag)), mean(reps(k)), sum(slots)/n, ...
     sum(slots)/(geo.T*cfg.nslots), mean(S.d_old(k)), a(2), mean(S.d_ms(k)), b, mean(S.d_net(k)), c, ...
     n, sum(~isnan(S.step)), sum(S.held), mean(S.held)];
end
function ok = harq_round(cfg, scn, geo, ph, fdec, i, a, t)
if a > size(scn.X,2), error('rr_run_scheme:Amax','HARQ round exceeds pre-drawn attempts'); end
g = 0; if ph.fading_on, g = rr_fade_dB(scn.X(i,a), ph.K_dB); end
ok = scn.uh(i,a) < 1 - min(1, ph.PER_scale*rr_per(fdec(t + (scn.ue(i)-1)*geo.T), ph.EbN0_dB + g, ph.df, ph.L_bits));
end
function v = pctl(x, p)
if isempty(x), v = nan(size(p)); else, v = prctile(x, p); v = v(:)'; end
end
