function save_base_ws(fname)
% Saves the numeric/char/struct/cell/logical variables of the base
% workspace (i.e. the variables a script left behind) to fname. Figure
% handles and other graphics objects are skipped. Used only by the PER-fix
% rerun harness to capture numbers from scripts that do not save a .mat.
v = evalin('base','whos');
keep = {};
for k = 1:numel(v)
    if any(strcmp(v(k).class, {'double','single','char','struct','cell','logical', ...
            'int8','int16','int32','int64','uint8','uint16','uint32','uint64','string'}))
        keep{end+1} = v(k).name; %#ok<AGROW>
    end
end
S = struct();
for k = 1:numel(keep)
    S.(keep{k}) = evalin('base', keep{k});
end
save(fname, '-struct', 'S');
fprintf('[harness] saved %d workspace variables to %s\n', numel(keep), fname);
end
