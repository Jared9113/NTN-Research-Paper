% Hold statistics quoted in the paper, 1 ms grid, 200 runs. Wait = first slot used minus arrival.
here = fileparts(fileparts(mfilename('fullpath'))); addpath(here);
for a = [400 800]
    for x = [30 0; 90 0; 30 500; 90 500]'
        for k = {'DAARS','FRS'}
            c = rr_defaults(); c.area = a*1e3; c.grid = '1ms'; w = []; nh = 0; n = 0; okh = 0; ns = 0;
            for r = 1:200
                q = rr_scenario(c,1000,r); g = rr_geometry(c,q.UE_pos);
                [~,X] = rr_run_scheme(c,q,g,rr_scheme(k{1},'N',3,'hold_s',x(1),'hold_sigma',x(2)));
                i = X.held & ~isnan(X.step); w = [w; (X.step(i)-1)*0.1 + X.off(i)*1e-3 - q.torig(i)]; %#ok<AGROW>
                nh = nh+sum(X.held); n = n+q.M; okh = okh+sum(X.ok(X.held)); ns = ns+sum(X.held & isnan(X.step));
            end
            fprintf('HOLD %g km %-5s limit %g s sigma %g Hz: held %.2f%% | mean wait of held %.1f s | max wait %.1f s | held that succeed %.1f%% | held never sent %.2f%%\n', a, k{1}, x(1), x(2), 100*nh/n, mean(w), max(w), 100*okh/nh, 100*ns/nh);
        end
    end
end
