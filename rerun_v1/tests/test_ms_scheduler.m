function test_ms_scheduler()
% Checks of rr_schedule_ms. (1) If all arrivals sit on 0.1 s boundaries the 1 ms
% scheduler must reproduce rr_schedule and rr_harq (first round) exactly.
% (2) With continuous arrivals, every schedule must satisfy the slot rules.
addpath(fileparts(fileparts(mfilename('fullpath')))); nf = 0; n = 0;
C = [600 100 1/20 1/450; 862.1 100 1/20 1/450; 120 800 1/2 1/300; 300 400 1/20 1/450];
sc = [rr_scheme('FRS','N',2) rr_scheme('FRS','N',3) rr_scheme('FRS','N',5) rr_scheme('THR') rr_scheme('ZONE') ...
      rr_scheme('MIX','N',2,'q',.5) rr_scheme('DAARS') rr_scheme('DAARS','hold_s',90) rr_scheme('DAARS','hold_s',30,'hold_sigma',500) rr_scheme('DAARS','trem_err',30)];
for c = 1:size(C,1)
    cfg = rr_defaults(); cfg.dur = C(c,1); cfg.area = C(c,2)*1e3; cfg.lam_p = C(c,3); cfg.lam_r = C(c,4);
    scn = rr_scenario(cfg, 4321, c); geo = rr_geometry(cfg, scn.UE_pos); T = geo.T;
    q = scn; a = rr_first_step(scn.torig, geo.tgrid); q.torig = (a-1)*cfg.dt;       % arrivals on boundaries
    c1 = cfg; c1.grid = '1ms'; cs = c1; cs.slot_pos = floor((0:7)*12.5); cb = c1; cb.slot_pos = 0:7;
    for s = sc
        [~,A] = rr_run_scheme(cfg,q,geo,s);
        for cc = {c1, cb}
            [~,B] = rr_run_scheme(cc{1},q,geo,s);
            chk(isequaln(A.step,B.step) && isequal(A.nrep,B.nrep) && isequal(A.off,B.off) && isequal(A.held,B.held) && isequal(A.ok,B.ok), s.kind, 'boundary arrivals == old scheduler');
        end
        for cc = {c1, cs}, [~,B] = rr_run_scheme(cc{1},scn,geo,s); rules(B, s.kind); end
    end
    if C(c,2) == 100
        for r = [false true], for cc = {c1, cs} %#ok<ALIGN>
            [m,B] = rr_run_scheme(cc{1},scn,geo,rr_scheme('HARQ','rtt',r)); k = ~isnan(B.step);
            chk(all(B.d_ms(B.ok) >= 1e-3-1e-9) && m(6) <= 1 && all(B.rounds(k) >= 1), 'HARQ', sprintf('rules, rtt=%d, mean rounds %.4f delay %.5f', r, mean(B.rounds), m(9)));
        end, end
    end
end
fprintf('MS SCHEDULER: %d checks, %d failed\n', n, nf); assert(nf == 0);
    function rules(B, nm)
        k = find(~isnan(B.step)); st = (B.step(k)-1)*100 + B.off(k); en = (B.step(k)-1)*100 + B.eoff(k);
        [~, o] = sort(st); u = accumarray(B.step(k), B.nrep(k), [T 1]);
        chk(all(st*1e-3 >= scn.torig(k)-1e-8), nm, 'no start before arrival');
        chk(all(st(o(2:end)) >= en(o(1:end-1))), nm, 'no two messages overlap');
        chk(max(u) <= cfg.nslots, nm, 'at most 8 slots per frame');
        chk(all(B.eoff(k) <= 100) && all(B.eoff(k)-B.off(k) >= B.nrep(k)), nm, 'stays inside the frame');
        chk(all(geo.link(B.step(k) + (scn.ue(k)-1)*T)), nm, 'UE linked when served');
        chk(all(abs(B.d_ms(B.ok) - B.d_old(B.ok) - (B.eoff(B.ok)-B.off(B.ok))*1e-3) < 1e-9), nm, 'delay bookkeeping');
    end
    function chk(x, a_, b_), n = n+1; nf = nf + ~x; if ~x || strcmp(a_,'HARQ'), fprintf('case %d %-6s %-55s %d\n', c, a_, b_, x); end, end
end
