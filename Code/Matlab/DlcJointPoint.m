function [part_x, part_y, num_valid_parts, part_mean_likelihood] = DlcJointPoint(tbl_dlc, str_part, p_thresh)

if ~exist('p_thresh', 'var') || isempty(p_thresh)
    p_thresh = 0.9;
end

idx_part = find(startsWith(tbl_dlc.Properties.VariableNames, str_part, 'IgnoreCase', true));
temp_part_center = tbl_dlc{:, idx_part};
temp_part_center = reshape(temp_part_center, size(temp_part_center, 1), 3, numel(idx_part)/3);
part_likelihood = temp_part_center(:, 3, :);
part_mean_likelihood = mean(part_likelihood, ndims(part_likelihood));
mask_invalid = part_likelihood < p_thresh;
mask_invalid = repmat(mask_invalid, [1 3 1]);
temp_part_center(mask_invalid) = NaN;
part_x = mean(squeeze(temp_part_center(:, 1, :)), 2, 'omitnan');
part_y = mean(squeeze(temp_part_center(:, 2, :)), 2, 'omitnan');
num_valid_parts = sum(squeeze(~isnan(temp_part_center(:, 3, :))), 2);
