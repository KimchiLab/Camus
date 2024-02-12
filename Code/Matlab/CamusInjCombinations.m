name_light = {'Dark'};
name_substance = {'Scopolamine', 'Saline', 'LPS', 'None'};
% name_light = {'Light', 'Dark'};
% name_substance = {'Scopolamine', 'Saline', 'LPS'};

idx_perm = perms(1:(numel(name_substance) * numel(name_light)));
for i_perm = 1:size(idx_perm, 1)
    for i_col = 1:size(idx_perm, 2)
        fprintf('%s-%s\t', ...
            name_light{1 + mod(idx_perm(i_perm, i_col), numel(name_light))}, ...
            name_substance{1 + mod(idx_perm(i_perm, i_col), numel(name_substance))} );
    end
    fprintf('\n');
end
fprintf('\n');


