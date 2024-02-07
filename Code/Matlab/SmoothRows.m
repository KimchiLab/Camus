function smooth_data = SmoothRows(data, smooth_win)

% If single scalar is passed in, then using this as a simple average across bins
if 1 == numel(smooth_win)
    smooth_win = ones(1, smooth_win) / smooth_win;
end

if numel(smooth_win)
    smooth_data = conv2(1, smooth_win, data, 'same');  % Smooth Peri
else
    smooth_data = data;
end

% smooth_data = conv2(1, smooth_win, data, 'valid');  % Smooth Peri
