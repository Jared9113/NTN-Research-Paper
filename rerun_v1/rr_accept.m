function ok = rr_accept(dirn, items)
% Acceptance checks that compare items with R1 in the same output folder.
p1 = load(fullfile(dirn,'part_R1.mat')); B = p1.dur_600; mn = rr_metric_names(); ok = true;
g = @(R,n) squeeze(R.V(:,strcmp(R.names,n),:));
for it = items(:)'
    p = load(fullfile(dirn,['part_' it{1} '.mat']));
    switch it{1}
    case 'R2'
        for q = p.mixcal
            id = strrep(num2str(q.dur),'.','p'); a = g(p.(['mix_' id]),'FRS-mix'); b = g(p1.(['dur_' id]),'DAARS');
            s = strcmp(mn,'slots_per_gen');
            fprintf('R2 %gs: mix %d/%d q=%.4f | DAARS slots/gen %.4f, mix %.4f (diff %+.4f) | q for a 3/4 mix would be %.3f\n', q.dur, q.n, q.n+1, q.q, mean(b(:,s)), mean(a(:,s)), mean(a(:,s)-b(:,s)), q.q34);
        end
    case 'R4'
        R = p.pos_100km;
        chk('R4 sigma=0 DAARS == R1', isequaln(g(R,'DAARS s=0km run'), g(B,'DAARS')));
        chk('R4 sigma=0 Threshold == R1', isequaln(g(R,'Threshold s=0km run'), g(B,'Threshold')));
        chk('R4 FRS2, FRS3 == R1', isequaln(g(R,'FRS2'),g(B,'FRS2')) && isequaln(g(R,'FRS3'),g(B,'FRS3')));
        c = sum(cat(4, R.aux.conf),4); c0 = c(:,:,1);
        chk('R4 sigma=0 confusion matrix diagonal', isequal(c0, diag(diag(c0))));
    case 'R5'
        R = p.attrib;
        for s = {'FRS2','FRS3','DAARS'}
            chk(['R5 D1 F1 == R1 ' s{1}], isequaln(g(R,[s{1} ' D1 F1']), g(B,s{1})));
            for f = {'F0','F1'}
                d = g(R,[s{1} ' D0 ' f{1}]) - g(R,[s{1} ' D1 ' f{1}]);
                chk(sprintf('R5 Doppler-off >= Doppler-on, %s %s (mean %+.4f, worst run %+.4f)', s{1}, f{1}, mean(d(:,1)), min(d(:,1))), mean(d(:,1)) >= 0);
            end
        end
        chk('R5 EbN0=8, K=7, 15 kHz, same fade == R1', isequaln(g(p.ebn0,'FRS2 EbN0=8'),g(B,'FRS2')) && isequaln(g(p.rician,'DAARS K=7'),g(B,'DAARS')) && ...
            isequaln(g(p.scs,'FRS3 15kHz'),g(B,'FRS3')) && isequaln(g(p.indep,'FRS2 same fade'),g(B,'FRS2')));
    case 'R6'
        R = p.hold_100km;
        chk('R6 100 km no hold == R1', isequaln(g(R,'DAARS'),g(B,'DAARS')) && isequaln(g(R,'FRS2'),g(B,'FRS2')));
        chk('R6 100 km exact hold changes nothing', isequaln(g(R,'DAARS hold=90 s=0'),g(R,'DAARS')) && isequaln(g(R,'FRS2 hold=90 s=0'),g(R,'FRS2')));
        for k = {'hold_400km','hold_800km'}
            h = cellfun(@(x) mean(subsref(g(p.(k{1}),[x ' hold=90 s=0']),struct('type','()','subs',{{':',strcmp(mn,'frac_held')}}))), {'FRS2','FRS3','Threshold','DAARS'});
            fprintf('R6 %s share held (90 s): %s\n', k{1}, mat2str(h,5));
        end
    end
end
fprintf('ACCEPT %s: %d\n', dirn, ok);
    function chk(t, c), fprintf('%-75s %s\n', t, char(80*c*[1 0 0 0]+70*~c*[1 0 0 0]+c*[0 65 83 83]+~c*[0 65 73 76])); ok = ok && c; end
end
