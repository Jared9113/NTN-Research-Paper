function rr_figures(dirn)
% All figures, drawn only from <dirn>/results.mat. PNG (200 dpi) + EPS.
% A scheme keeps the same colour and marker in every figure.
A = load(fullfile(dirn,'results.mat')); out = fullfile(dirn,'figures'); if ~exist(out,'dir'), mkdir(out); end
mn = A.meta.metrics; ink = [.1 .1 .1]; mute = [.4 .4 .4];
key = {'FRS2','FRS3','Zone','Threshold','DAARS'};
lab = {'FRS N_{rep}=2','FRS N_{rep}=3','Zone-based','Threshold-based','DAARS'};
hx = {'257de0','f47230','00b894','f2a600','6a4ce2'}; mk = {'o','s','^','d','p'};
col = cell2mat(cellfun(@(h) [hex2dec(h(1:2)) hex2dec(h(3:4)) hex2dec(h(5:6))]/255, hx', 'Uni', 0));
DU = {'30','60','120','180','300','600','862p1'}; D = cellfun(@(d) A.R1.(['dur_' d]).cfg.dur, DU);

% Fig. 5: duration sweep, five schemes, seven durations
f = newfig(17,10); hold on;
for k = 1:5
    [y,e] = cellfun(@(d) st(A.R1.(['dur_' d]),key{k},'succ'), DU);
    errorbar(D,y,e,['-' mk{k}],'Color',col(k,:),'LineWidth',1.5,'MarkerFaceColor',col(k,:),'MarkerSize',6);
end
set(gca,'XScale','log','XTick',D,'XTickLabel',arrayfun(@num2str,D,'Uni',0),'XMinorTick','off'); xlim([27 960]);
xlabel('Simulated pass duration (s, log scale)'); ylabel('Success probability (paging + registration)');
legend(lab,'Location','eastoutside','Box','off'); fin(f,'fig05_duration_sweep');

% Fig. 6: registration delay CDF, 1 ms scheduling grid, slots anywhere in the frame (v = 1).
% figR3: the same next to 8 fixed, evenly spread slots (v = 2).
for v = 1:2
if v == 1, f = newfig(12,8.5); else, f = newfig(19,8.5); end
g = {'dur_600','spread_600'}; tt = {'Up to 8 slots anywhere in 100 ms','8 fixed slots, one every 12.5 ms'}; xl = [10 100]; ls = {'-','--','','-.','-'};
for p = 1:v
    subplot(1,v,p); hold on; R = A.R3.(g{p}); hd = [];
    for k = [1 2 5]
        x = []; i = strcmp(R.names,key{k}); for r = 1:R.N, x = [x; R.aux(r).pool{i}(:,2)]; end %#ok<AGROW>
        x = sort(1e3*x); hd(end+1) = stairs([0; x],(0:numel(x))'/numel(x),ls{k},'Color',col(k,:),'LineWidth',1.7); %#ok<AGROW>
    end
    xlim([0 xl(p)]); ylim([0 1]); xlabel('Registration delay (ms)'); if v == 2, title(tt{p},'FontWeight','normal'); end
    if p == 1, ylabel('Cumulative probability'); legend(hd,lab([1 2 5]),'Location','southeast','Box','off'); end
end
fn = {'fig06_delay_cdf','figR3_slot_placement'}; fin(f,fn{v});
end

% Fig. 7: utilisation and success against load
f = newfig(19,8.5); Lr = arrayfun(@(k) 60*A.R1.(sprintf('load_%d',k)).cfg.lam_p,1:8);
for p = 1:2
    subplot(1,2,p); hold on; m = {'util','succ'}; sc = [100 1];
    for k = [1 5]
        [y,e] = arrayfun(@(i) st(A.R1.(sprintf('load_%d',i)),key{k},m{p}),1:8);
        errorbar(Lr,sc(p)*y,sc(p)*e,['-' mk{k}],'Color',col(k,:),'LineWidth',1.5,'MarkerFaceColor',col(k,:),'MarkerSize',5);
    end
    xlabel('Paging arrivals per UE per minute'); yl = {'Slot utilisation (%)','Success probability'}; ylabel(yl{p});
    if p == 1, legend(lab([1 5]),'Location','northwest','Box','off'); end
end
fin(f,'fig07_load_sweep');

% Fig. 9: centre vs edge (runs without a centre UE excluded)
f = newfig(12,8.5); R = A.R1.dur_600; E = cat(3,R.aux.edge); hold on; nm = {'Centre (< 15 km)','Edge (35-50 km)'}; kk = [1 5];
for s = 1:2
    e = squeeze(E(strcmp(R.names,key{kk(s)}),:,:))'; x = {e(:,1)./e(:,2), e(:,3)./e(:,4)};
    y = cellfun(@nanmean,x); h = cellfun(@(z) 1.96*nanstd(z)/sqrt(sum(~isnan(z))),x);
    errorbar((1:2)+0.12*(2*s-3),y,h,mk{kk(s)},'Color',col(kk(s),:),'MarkerFaceColor',col(kk(s),:),'LineWidth',1.5,'MarkerSize',7);
end
set(gca,'XTick',1:2,'XTickLabel',nm); xlim([.5 2.5]); ylabel('Success probability'); legend(lab(kk),'Location','eastoutside','Box','off'); fin(f,'fig09_centre_edge');

% Fig. 10: trade-off on the slot axis
f = newfig(15,9.5); hold on; R = A.R1.dur_600; n = {'FRS2','FRS3','FRS4','FRS5'};
x = cellfun(@(s) st(R,s,'slots_per_gen'),n); [y,e] = cellfun(@(s) st(R,s,'succ'),n);
errorbar(x,y,e,'-o','Color',col(1,:),'LineWidth',1.5,'MarkerFaceColor',col(1,:));
for k = [4 5], [y1,e1] = st(R,key{k},'succ'); errorbar(st(R,key{k},'slots_per_gen'),y1,e1,mk{k},'Color',col(k,:),'MarkerFaceColor',col(k,:),'LineWidth',1.5,'MarkerSize',8); end
for i = 1:4, text(x(i)+.06,y(i)-.0035,sprintf('N_{rep}=%d',i+1),'Color',mute,'FontSize',8); end
xlim([1.7 5.5]); xlabel('Slots consumed per generated message'); ylabel('Success probability'); legend({'FRS, N_{rep} = 2 to 5','Threshold-based','DAARS'},'Location','southeast','Box','off'); fin(f,'fig10_tradeoff');

% Fig. 11 and 12: dot plots
R = A.R1.ablation; dots(R,{'FRS2','Doppler-only','Priority-only (no Doppler)','Doppler+Priority','Full DAARS'},{'FRS N_{rep}=2','Doppler only','Priority only','Doppler + priority','Full DAARS'},'fig11_ablation');
dots(A.R1.dur_600,{'Zone','FRS2','DAARS','Threshold','FRS3','FRS4','FRS5','HARQ'},{'Zone-based','FRS N_{rep}=2','DAARS','Threshold-based','FRS N_{rep}=3','FRS N_{rep}=4','FRS N_{rep}=5','HARQ (idealised)'},'fig12_all_schemes');

% R4: position error, DAARS against per-UE pre-compensation
f = newfig(22,8.5); ar = [100 400 800]; sg = [0 1 10 50];
for a = 1:3
    subplot(1,3,a); hold on; R = A.R4.(sprintf('pos_%dkm',ar(a))); g = {'DAARS','Threshold','FRS2-precomp','FRS3-precomp'}; ck = [5 4 1 2];
    for k = 1:4
        [y,e] = arrayfun(@(s) st(R,sprintf('%s s=%dkm run',g{k},s),'succ'),sg);
        errorbar(1:4,y,e,['-' mk{ck(k)}],'Color',col(ck(k),:),'LineWidth',1.5,'MarkerFaceColor',col(ck(k),:),'MarkerSize',5);
    end
    set(gca,'XTick',1:4,'XTickLabel',{'0','1','10','50'}); xlim([.7 4.3]); ylim([.3 .95]); title(sprintf('%d km area',ar(a)),'FontWeight','normal');
    xlabel('Position error \sigma (km)'); if a == 1, ylabel('Success probability'); legend({'DAARS','Threshold','FRS-2, pre-comp.','FRS-3, pre-comp.'},'Location','southwest','Box','off'); end
end
fin(f,'figR4_position_error');

% R6: success against hold limit
f = newfig(19,9); hh = [0 10 30 90]; c4 = {'FRS2','FRS3','Threshold','DAARS'}; ck = [1 2 4 5];
for a = 1:2
    subplot(1,2,a); hold on; R = A.R6.(sprintf('hold_%dkm',ar(a+1)));
    for k = 1:4
        nm = [c4(k) arrayfun(@(h) sprintf('%s hold=%d s=0',c4{k},h),hh(2:4),'Uni',0)]; [y,e] = cellfun(@(s) st(R,s,'succ'),nm);
        errorbar(hh,y,e,['-' mk{ck(k)}],'Color',col(ck(k),:),'LineWidth',1.5,'MarkerFaceColor',col(ck(k),:),'MarkerSize',5);
    end
    xlim([-4 95]); set(gca,'XTick',hh); xlabel('Hold limit T_{hold} (s), exact knowledge'); title(sprintf('%d km area',ar(a+1)),'FontWeight','normal');
    if a == 1, ylabel('Success probability'); legend(lab(ck),'Location','northwest','Box','off'); end
end
fin(f,'figR6_hold_gain');

    function dots(R,n,l,fn)
        f = newfig(15,1.1*numel(n)+3); hold on; [y,e] = cellfun(@(s) st(R,s,'succ'),n); N = numel(n);
        for i = 1:N, plot([y(i)-e(i) y(i)+e(i)],[i i],'-','Color',col(1,:),'LineWidth',2); plot(y(i),i,'o','Color',col(1,:),'MarkerFaceColor',col(1,:),'MarkerSize',7); text(y(i)+e(i)+.02*(max(y)-min(y)),i,sprintf('%.4f',y(i)),'Color',ink,'FontSize',8); end
        set(gca,'YTick',1:N,'YTickLabel',l,'YDir','reverse'); ylim([.4 N+.6]); r = max(y)-min(y); xlim([min(y)-.06*r max(y)+.16*r]); xlabel('Success probability, 600 s (95% interval)'); fin(f,fn);
    end
    function [m,e] = st(R,s,q), xv = R.V(:,strcmp(R.names,s),strcmp(mn,q)); m = nanmean(xv); e = 1.96*nanstd(xv)/sqrt(sum(~isnan(xv))); end
    function f = newfig(w,h), f = figure('Visible','off','Color','w','Units','centimeters','Position',[2 2 w h],'PaperPositionMode','auto','Renderer','painters'); end
    function fin(f,nm)
        ax = findall(f,'Type','axes'); set(ax,'FontSize',9,'FontName','Times New Roman','Box','off','XColor',mute,'YColor',mute,'YGrid','on','XGrid','off','GridColor',[.7 .7 .7],'GridAlpha',.35,'TickDir','out');
        set(findall(f,'Type','text'),'FontName','Times New Roman');
        for q = ax'
            ps = q.Position; d1 = max(0,.19-ps(2)); ps = [ps(1) ps(2)+d1 ps(3) ps(4)-d1]; if strncmp(nm,'fig11',5) || strncmp(nm,'fig12',5), ps([1 3]) = [.25 .7]; end
            q.Position = ps;
        end
        for q = ax', set([q.XLabel q.YLabel q.Title],'Color',ink); end
        print(f,fullfile(out,nm),'-dpng','-r200'); print(f,fullfile(out,nm),'-depsc2'); close(f);
    end
end
