% Define parameters
target_x = 15;
target_y = 7.2;
initial_x = 9;
initial_y = 4.4;
initial_theta =45; % Start with 0 degrees
velocity = 0.05; % Constant velocity in m/s

% Load the FIS
fis = readfis('VehicleNavigation.fis');

% Define obstacles as [x_min, x_max, y_min, y_max]
obstacles = [
    10, 15, 0, 5;  % Rectangle 1
    11, 15, 5, 6;  % Rectangle 2
    12, 15, 6, 7;  % Rectangle 3
];

% Simulation parameters
dt = 0.1; % Time step in seconds
max_time = 1100; % Maximum simulation time in seconds
num_steps = round(max_time / dt);

% Initialize variables
x = initial_x;
y = initial_y;
theta = initial_theta;
trajectory = [x, y];
maxVerticalDistance = 15;  % Example value
maxHorizontalDistance = 10;  % Example value
% Run the simulation
for step = 1:num_steps
    % Calculate distances to the target and normalize them
    
   
    dv=calculateVerticalDistanceToObstacle(x, y, obstacles);
    dh=calculateHorizontalDistanceToObstacle(x, y, obstacles);
    % Evaluate the FIto get delta_theta
    % Normalize distances
     
    dv=min(dv,1);
    dh=min(dh,1);

    try
        delta_theta = evalfis(fis, [dv, dh, theta]);
    catch ME
        warning('Error evaluating FIS: %s', ME.message);
        delta_theta = 0; % Default to 0 if there's an error
    end
    
    % Get membership names for dv and dh
    % Debug output for each step
    %{
    fprintf('Step %d:\n', step);
    fprintf('  dv = %.2f \n', dv);
    fprintf('  dh = %.2f \n', dh);
    fprintf('  theta = %.2f\n', theta);
    fprintf('  delta_theta = %.2f\n', delta_theta);
    %}
    
    % Update the vehicle's heading
    theta = theta + delta_theta;
    
    % Ensure theta is within [-180, 180]
    theta = mod(theta + 180, 360) - 180;
    
    
    % Update vehicle's position using constant velocity
    x = x + velocity * cosd(theta) * dt;
    y = y + velocity * sind(theta) * dt;
    
    % Record the trajectory
    trajectory = [trajectory; x, y];
    
    % Check if the vehicle is close enough to the target
    
    if abs(x-target_x)<0.005 && abs(y-target_y)<0.5
        fprintf('Vehicle reached the target at (%.2f, %.2f) in %.2f seconds.\n', x, y, step * dt);
        break;
    end
    % Check for collisions with obstacles
    if checkCollision(x, y, obstacles)
        fprintf('Vehicle collided with an obstacle at (%.2f, %.2f) in %.2f seconds.\n', x, y, step * dt);
        break;
    end
end
% Plot the trajectory
figure;
plot(trajectory(:,1), trajectory(:,2), 'b-o');
hold on;

% Plot obstacles
for i = 1:size(obstacles, 1)
    rectangle('Position', [obstacles(i, 1), obstacles(i, 3), ...
                            obstacles(i, 2) - obstacles(i, 1), ...
                            obstacles(i, 4) - obstacles(i, 3)], ...
              'FaceColor', [0.5, 0.5, 0.5], 'EdgeColor', 'k');
end

% Plot the target
plot(target_x, target_y, 'r*', 'MarkerSize', 10);
xlabel('X Position');
ylabel('Y Position');
title('Vehicle Trajectory');
legend('Path', 'Target', 'Obstacles');
grid on;

% Show final position
fprintf('Final position: (%.2f, %.2f)\n', x, y);

% Collision detection function
function collision = checkCollision(x, y, obstacles)
    collision = false;
    for i = 1:size(obstacles, 1)
        if x >= obstacles(i, 1) && x <= obstacles(i, 2) && y >= obstacles(i, 3) && y <= obstacles(i, 4)
            collision = true;
            return;
        end
    end
end
function dv = calculateVerticalDistanceToObstacle(x, y, obstacles)
    % Initialize distance as infinity
    dv = 15;
    
    % Loop through each obstacle
    for i = 1:size(obstacles, 1)
        x1 = obstacles(i, 1);
        x2 = obstacles(i, 2);
        y1 = obstacles(i, 3);
        y2 = obstacles(i, 4);
        
        % Check vertical distance to the nearest edge within the x bounds
        if x >= x1 && x <= x2
            dv = min(dv, min(abs(y - y1), abs(y - y2)));
        end
    end
end

function dh = calculateHorizontalDistanceToObstacle(x, y, obstacles)
    % Initialize distance as infinity
    dh = 10;
    
    % Loop through each obstacle
    for i = 1:size(obstacles, 1)
        x1 = obstacles(i, 1);
        x2 = obstacles(i, 2);
        y1 = obstacles(i, 3);
        y2 = obstacles(i, 4);
        
        % Check horizontal distance to the nearest edge within the y bounds
        if y >= y1 && y <= y2
            dh = min(dh, min(abs(x - x1), abs(x - x2)));
        end
    end
end