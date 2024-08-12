function ellipse_T = fit_ellipse(x, y, axis_handle)
    % Fit an ellipse to the given x and y points
    
    % Initialize variables and parameters
    orientation_tolerance = 1e-3;
    regularization_term = 1e-10; % Small regularization term
    ellipse_T = struct('a', [], 'b', [], 'phi', [], 'X0', [], 'Y0', [], 'X0_in', [], 'Y0_in', [], 'long_axis', [], 'short_axis', [], 'status', '');
    % Prepare vectors, must be column vectors
    x = x(:);
    y = y(:);
    % Remove bias of the ellipse to make matrix inversion more accurate (will be added later on)
    mean_x = mean(x);
    mean_y = mean(y);
    x = x - mean_x;
    y = y - mean_y;
    % Estimation for the conic equation of the ellipse
    X = [x.^2, x.*y, y.^2, x, y];
    
    % Add regularization term to the diagonal of the matrix
    XtX = X' * X + regularization_term * eye(size(X, 2));
    
    % Use the pseudo-inverse directly
    try
        a = sum(X) / pinv(XtX);
    catch
        warning('Matrix inversion failed. Unable to fit ellipse.');
        return;
    end
    % Extract parameters from the conic equation
    [a, b, c, d, e] = deal(a(1), a(2), a(3), a(4), a(5));
    % Remove the orientation from the ellipse if necessary
    if min(abs(b/a), abs(b/c)) > orientation_tolerance
        orientation_rad = 1/2 * atan(b / (c - a));
        cos_phi = cos(orientation_rad);
        sin_phi = sin(orientation_rad);
        [a, b, c, d, e] = deal(...
            a * cos_phi^2 - b * cos_phi * sin_phi + c * sin_phi^2, ...
            0, ...
            a * sin_phi^2 + b * cos_phi * sin_phi + c * cos_phi^2, ...
            d * cos_phi - e * sin_phi, ...
            d * sin_phi + e * cos_phi);
        [mean_x, mean_y] = deal(...
            cos_phi * mean_x - sin_phi * mean_y, ...
            sin_phi * mean_x + cos_phi * mean_y);
    else
        orientation_rad = 0;
        cos_phi = cos(orientation_rad);
        sin_phi = sin(orientation_rad);
    end
    % Check if conic equation represents an ellipse
    test = a * c;
    if test > 0
        status = '';
    elseif test == 0
        status = 'Parabola found';
        warning('fit_ellipse: Did not locate an ellipse');
        return;
    else
        status = 'Hyperbola found';
        warning('fit_ellipse: Did not locate an ellipse');
        return;
    end
    % If we found an ellipse, return its data
    if test > 0
        % Ensure coefficients are positive as required
        if a < 0, [a, c, d, e] = deal(-a, -c, -d, -e); end
        % Final ellipse parameters
        X0 = mean_x - d / (2 * a);
        Y0 = mean_y - e / (2 * c);
        F = 1 + (d^2) / (4 * a) + (e^2) / (4 * c);
        [a, b] = deal(sqrt(abs(F / a)), sqrt(abs(F / c)));
        long_axis = 2 * max(a, b);
        short_axis = 2 * min(a, b);
        % Rotate the axes backwards to find the center point of the original tilted ellipse
        R = [cos_phi sin_phi; -sin_phi cos_phi];
        P_in = R * [X0; Y0];
        X0_in = P_in(1);
        Y0_in = P_in(2);
        % Pack ellipse into a structure
        ellipse_T = struct(...
            'a', a, ...
            'b', b, ...
            'phi', orientation_rad, ...
            'X0', X0, ...
            'Y0', Y0, ...
            'X0_in', X0_in, ...
            'Y0_in', Y0_in, ...
            'long_axis', long_axis, ...
            'short_axis', short_axis, ...
            'status', status);
    end
    % Check if we need to plot an ellipse with its axes
    if nargin > 2 && ~isempty(axis_handle) && test > 0
        % Rotation matrix to rotate the axes with respect to an angle phi
        R = [cos_phi sin_phi; -sin_phi cos_phi];
        % The axes
        ver_line = [[X0 X0]; Y0 + b * [-1 1]];
        horz_line = [X0 + a * [-1 1]; [Y0 Y0]];
        new_ver_line = R * ver_line;
        new_horz_line = R * horz_line;
        % The ellipse
        theta_r = linspace(0, 2 * pi);
        ellipse_x_r = X0 + a * cos(theta_r);
        ellipse_y_r = Y0 + b * sin(theta_r);
        rotated_ellipse = R * [ellipse_x_r; ellipse_y_r];
        % Draw
        hold_state = get(axis_handle, 'NextPlot');
        set(axis_handle, 'NextPlot', 'add');
        plot(new_ver_line(1, :), new_ver_line(2, :), 'r');
        plot(new_horz_line(1, :), new_horz_line(2, :), 'r');
        plot(rotated_ellipse(1, :), rotated_ellipse(2, :), 'r');
        set(axis_handle, 'NextPlot', hold_state);
    end
end
