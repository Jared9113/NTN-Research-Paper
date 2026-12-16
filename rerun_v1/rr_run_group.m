function R = rr_run_group(g, N, base)
% N seeded runs of one group. parfor only spreads runs over workers: every run
% owns its streams, so results do not depend on the number of workers.
nS = numel(g.schemes); nM = numel(rr_metric_names());
V = nan(N, nS, nM); aux = cell(N,1); cfg = g.cfg; sch = g.schemes; ax = g.aux;
has = @(f) isfield(ax,f) && ax.(f);
doE = has('edge'); doP = has('pool'); doC = has('confusion'); doS = has('catshare');
parfor r = 1:N
    scn = rr_scenario(cfg, base, r); geo = rr_geometry(cfg, scn.UE_pos);
    a = struct(); v = nan(nS, nM);
    ps = unique([sch.pos_sigma]); ps = ps(ps > 0);
    if ~isempty(ps)
        fe = struct('sigma',{},'mode',{},'f',{});
        for x = ps
            fe(end+1) = struct('sigma',x,'mode','run','f',rr_perturbed_residual(cfg,scn,geo,x,'run')); %#ok<PFBNS>
            fe(end+1) = struct('sigma',x,'mode','step','f',rr_perturbed_residual(cfg,scn,geo,x,'step'));
        end
        scn.fest = fe;
    end
    if doC
        tc = rr_cat(geo.fres, cfg.bounds_kHz); L = geo.link;
        a.conf = zeros(4,4,numel(scn.fest)+1); a.conf(:,:,1) = accumarray([tc(L) tc(L)],1,[4 4]);
        a.conf_key = [{'s=0km'}, arrayfun(@(e) sprintf('s=%gkm %s',e.sigma/1e3,e.mode), scn.fest, 'UniformOutput', false)];
        for k = 1:numel(scn.fest)
            pc = rr_cat(scn.fest(k).f, cfg.bounds_kHz); a.conf(:,:,k+1) = accumarray([tc(L) pc(L)],1,[4 4]);
        end
    end
    if doS
        tc = rr_cat(geo.fres, cfg.bounds_kHz); a.cat = accumarray(tc(geo.link),1,[4 1])';
    end
    if doE
        rad = sqrt(sum(scn.UE_pos(:,1:2).^2,2)); rm = rad(scn.ue); pg = scn.type == 1;
        zc = rm < 15e3; ze = rm >= 35e3 & rm <= 50e3;
        a.edge = nan(nS,8); a.nUE_center = sum(rad < 15e3);
    end
    if doP, a.pool = cell(nS,1); end
    for i = 1:nS
        [v(i,:), S] = rr_run_scheme(cfg, scn, geo, sch(i));
        if doE
            a.edge(i,:) = [sum(S.ok&zc) sum(zc) sum(S.ok&ze) sum(ze) sum(S.ok&zc&pg) sum(zc&pg) sum(S.ok&ze&pg) sum(ze&pg)];
        end
        if doP, k = S.ok & scn.type == 2; a.pool{i} = [S.d_old(k) S.d_ms(k) S.d_net(k)]; end
    end
    V(r,:,:) = reshape(v, [1 nS nM]); aux{r} = a;
end
R.id = g.id; R.cfg = cfg; R.schemes = sch; R.names = {sch.name}; R.metrics = rr_metric_names();
R.V = V; R.N = N; R.base = base; R.aux = [aux{:}];
end
