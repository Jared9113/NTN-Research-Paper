function G = rr_groups(item, q)
% Experiment definitions. Each group = one scenario configuration plus the list
% of schemes run on identical random inputs. q: calibrated mix (item R2).
G = struct('id',{},'cfg',{},'schemes',{},'aux',{});
d0 = rr_defaults(); D = d0.daars;
F = @(n,varargin) rr_scheme('FRS','N',n,'name',sprintf('FRS%d',n),varargin{:});
core = [F(2) F(3) F(4) F(5) nm('Zone','ZONE') nm('Threshold','THR') nm('DAARS','DAARS')];
durs = [30 60 120 180 300 600 862.1];
switch item
case 'R1'
    for d = durs
        c = d0; c.dur = d; s = core;
        if d == 600, s = [s nm('HARQ','HARQ')]; end %#ok<AGROW>
        for k = 1:numel(core), x = core(k); x.name = [x.name ' orig-order']; x.tie = 'original'; s = [s x]; end %#ok<AGROW>
        G(end+1) = grp(sprintf('dur_%s', strrep(num2str(d),'.','p')), c, s, struct('edge',d==600,'pool',d==600)); %#ok<AGROW>
    end
    s = [];
    for x = [0.5 1 1.5]
        for b = [F(2) F(3) F(4) F(5) nm('Threshold','THR') nm('DAARS','DAARS')]
            y = b; y.name = sprintf('%s x%.1f', b.name, x); y.phy = struct('PER_scale',x); s = [s y]; %#ok<AGROW>
        end
    end
    G(end+1) = grp('perscale', d0, s, struct());
    A = D; A.prio = 0; A.win = 0; B = D; B.win = 0; C = D; C.d1=0; C.d2=0; C.d3=0; C.win=0;
    s = [F(2) nm('Doppler-only','DAARS','daars',A) nm('Doppler+Priority','DAARS','daars',B) ...
         nm('Full DAARS','DAARS') nm('Priority-only (no Doppler)','DAARS','daars',C) F(1)];
    G(end+1) = grp('ablation', d0, s, struct());
    for d = [600 30]
        c = d0; c.dur = d; s = [F(2) F(3) nm('Threshold','THR')];
        for L = [0 1 5 10 30], s = [s nm(sprintf('DAARS L=%d',L),'DAARS','trem_err',L)]; end %#ok<AGROW>
        G(end+1) = grp(sprintf('trem_%d',d), c, s, struct()); %#ok<AGROW>
    end
    rates = linspace(1/60,1/2,8);
    for k = 1:8
        c = d0; c.lam_p = rates(k); c.lam_r = 1/300;
        s = [F(2) F(3) F(4) F(5) nm('DAARS','DAARS')];
        if k == 8, s = [s F(2,'name','FRS2 orig-order','tie','original') nm('DAARS orig-order','DAARS','tie','original')]; end %#ok<AGROW>
        G(end+1) = grp(sprintf('load_%d',k), c, s, struct()); %#ok<AGROW>
    end
case 'R3'
    % 1 ms scheduling grid: every paper table or figure that carries a delay
    G = [rr_groups('R1',[]), rr_groups('R6',[])];
    for k = 1:numel(G)
        G(k).cfg.grid = '1ms'; G(k).aux = struct('pool',strcmp(G(k).id,'dur_600'));
        n = {G(k).schemes.name}; G(k).schemes = G(k).schemes(~contains(n,'orig-order'));
        if strcmp(G(k).id,'dur_600'), G(k).schemes(end+1) = nm('HARQ RTT','HARQ','rtt',true); end
    end
    g = G(strcmp({G.id},'dur_600')); g.id = 'spread_600';            % 8 fixed, evenly spread slots
    g.cfg.slot_pos = floor((0:g.cfg.nslots-1)*100/g.cfg.nslots); G(end+1) = g;
case 'R2'
    for i = 1:numel(q)
        c = d0; c.dur = q(i).dur;
        G(end+1) = grp(sprintf('mix_%s', strrep(num2str(q(i).dur),'.','p')), c, ...
            nm('FRS-mix','MIX','N',q(i).n,'q',q(i).q), struct()); %#ok<AGROW>
    end
case 'R4'
    for a = [100 400 800]
        c = d0; c.area = a*1e3; s = [F(2) F(3)];
        for sg = [0 1 10 50]
            for mo = {'run','step'}
                if sg == 0 && strcmp(mo{1},'step'), continue; end
                o = {'pos_sigma',sg*1e3,'pos_mode',mo{1}}; lab = sprintf('s=%dkm %s', sg, mo{1});
                s = [s nm(['DAARS ' lab],'DAARS',o{:}) nm(['Threshold ' lab],'THR',o{:}) ...
                     F(2,'name',['FRS2-precomp ' lab],'precomp',true,o{:}) F(3,'name',['FRS3-precomp ' lab],'precomp',true,o{:})]; %#ok<AGROW>
            end
        end
        G(end+1) = grp(sprintf('pos_%dkm',a), c, s, struct('confusion',true)); %#ok<AGROW>
    end
case 'R5'
    base = [F(2) F(3) nm('DAARS','DAARS')]; s = [];
    for dop = [1 0], for fad = [1 0]
        s = [s tag(base, sprintf('D%d F%d',dop,fad), struct('doppler_on',logical(dop),'fading_on',logical(fad)))]; %#ok<AGROW>
    end, end
    G(end+1) = grp('attrib', d0, s, struct());
    s = []; for x = [6 8 10 12], s = [s tag(base, sprintf('EbN0=%d',x), struct('EbN0_dB',x))]; end %#ok<AGROW>
    G(end+1) = grp('ebn0', d0, s, struct());
    s = []; for x = [3 7 10], s = [s tag(base, sprintf('K=%d',x), struct('K_dB',x))]; end %#ok<AGROW>
    G(end+1) = grp('rician', d0, s, struct());
    s = [tag(base,'15kHz',struct('df',15e3)) tag(base,'30kHz fixed-kHz cats',struct('df',30e3))];
    t = tag(base,'30kHz rescaled cats',struct('df',30e3));
    for k = 1:3, t(k).bounds_kHz = 2*d0.bounds_kHz; end
    G(end+1) = grp('scs', d0, [s t], struct());
    b2 = [F(2) F(3)];
    G(end+1) = grp('indep', d0, [tag(b2,'same fade',struct()) tag(b2,'independent fades',struct('indep_fade',true)) nm('DAARS same fade','DAARS')], struct());
case 'R6'
    for a = [100 400 800]
        c = d0; c.area = a*1e3; s = [];
        for b = [F(2) F(3) nm('Threshold','THR') nm('DAARS','DAARS')]
            s = [s b]; %#ok<AGROW>
            for sg = [0 500], for h = [10 30 90]
                y = b; y.hold_s = h; y.hold_sigma = sg; y.name = sprintf('%s hold=%d s=%d', b.name, h, sg); s = [s y]; %#ok<AGROW>
            end, end
        end
        G(end+1) = grp(sprintf('hold_%dkm',a), c, [s F(4) F(5)], struct('catshare',true)); %#ok<AGROW>
    end
otherwise, error('rr_groups:item','unknown item %s', item);
end
end
function g = grp(id, c, s, a), g = struct('id',id,'cfg',c,'schemes',s,'aux',a); end
function s = nm(name, kind, varargin), s = rr_scheme(kind, 'name', name, varargin{:}); end
function s = tag(b, t, phy)
s = b; for k = 1:numel(s), s(k).name = [b(k).name ' ' t]; s(k).phy = phy; end
end
