function rr_driver(items, N, outdir)
% rr_driver({'R1','R2','R4','R5','R6'}, 200, 'results')
% Runs the items and writes <outdir>/part_<item>.mat plus a text log per item.
BASE = 1000; BASE_CAL = 500000;
here = fileparts(mfilename('fullpath')); addpath(here);
if ~exist(outdir,'dir'), mkdir(outdir); end
p = gcp('nocreate'); if isempty(p), p = parpool('local', 4); end
[~, h] = system(['git -C "' fileparts(here) '" rev-parse HEAD']);
[~, dirty] = system(['git -C "' fileparts(here) '" status --porcelain --untracked-files=no']);
for it = items(:)'
    item = it{1}; t0 = tic; part = struct();
    fid = fopen(fullfile(outdir, ['log_' item '.txt']), 'w');
    fprintf(fid, 'item %s | N=%d | seed base %d (stream k, run r: base+r+1e6*(k-1), mt19937ar)\n', item, N, BASE);
    fprintf(fid, 'MATLAB %s | %s | workers %d\ngit HEAD %s', version, datestr(now,31), p.NumWorkers, h);
    if isempty(strtrim(dirty)), fprintf(fid,'tracked files unmodified\n'); else, fprintf(fid,'MODIFIED TRACKED FILES:\n%s\n',dirty); end
    fprintf(fid, 'defaults: %s\n', jsonencode(rr_defaults()));
    q = [];
    if strcmp(item,'R2')
        q = rr_calibrate_mix(N, BASE_CAL); part.mixcal = q; t1 = toc(t0);
        fprintf(fid, 'calibration (%d runs, seed base %d, %.1f s): %s\n', N, BASE_CAL, t1, jsonencode(q));
    end
    G = rr_groups(item, q);
    for k = 1:numel(G)
        t1 = tic; R = rr_run_group(G(k), N, BASE); R.seconds = toc(t1); R.date = datestr(now,31);
        part.(G(k).id) = R;
        fprintf(fid, '\n[%s] %.1f s | area %g km, dur %g s, lam_p %.5f, lam_r %.5f\n', G(k).id, R.seconds, G(k).cfg.area/1e3, G(k).cfg.dur, G(k).cfg.lam_p, G(k).cfg.lam_r);
        for i = 1:numel(R.names)
            m = squeeze(mean(R.V(:,i,:),1,'omitnan'));
            fprintf(fid, '  %-34s succ %.4f reps %.3f slots/gen %.3f util %.4f d_old %.4f d_ms %.4f d_net %.4f held %.4f\n', R.names{i}, m([1 4 5 6 7 9 12 18]));
        end
        fprintf('%s %s done %.1f s\n', item, G(k).id, R.seconds);
    end
    part.seconds = toc(t0); fprintf(fid, '\nTOTAL %.1f s\n', part.seconds); fclose(fid);
    save(fullfile(outdir, ['part_' item '.mat']), '-struct', 'part', '-v7');
    fprintf('ITEM %s N=%d total %.1f s\n', item, N, part.seconds);
end
end
