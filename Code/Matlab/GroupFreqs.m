function [freqs, names, counts] = GroupFreqs(data)

if iscell(data) && isvector(data)
    [names, idx_a, hash_group] = unique(data, 'sorted');
else
    [names, idx_a, hash_group] = unique(data, 'sorted', 'rows');
end
counts = histcounts(hash_group, max(hash_group));
freqs = counts ./ sum(counts);

% if iscell(data) && isvector(data)
%     names = sortrows(unique(data));
% else
%     names = sortrows(unique(data, 'rows'));
% end
% num_groups = size(names, 1);
% 
% for i_group = 1:num_groups
%     idx_group = ismember(data, names(i_group,:), 'rows');
%     counts(i_group) = sum(idx_group);
% end
% 
% freqs = counts / size(data,1);
