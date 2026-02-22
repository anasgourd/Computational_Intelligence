data = readmatrix('epileptic_seizure_data.csv');

% Separate features and target variable
X = data(:, 2:end-1);
Y = data(:, end);

% Split the data into training and test sets (e.g., 80% training, 20% test)
[X_train, X_test, Y_train, Y_test] = stratified_split(X, Y, 0.20);

% Normalize the training data
xmin_train = min(X_train, [], 1);
xmax_train = max(X_train, [], 1);
X_train = (X_train - repmat(xmin_train, [length(X_train) 1])) ./ (repmat(xmax_train, [length(X_train) 1]) - repmat(xmin_train, [length(X_train) 1]));

% Normalize the test data using training set statistics
X_test = (X_test - repmat(xmin_train, [length(X_test) 1])) ./ (repmat(xmax_train, [length(X_test) 1]) - repmat(xmin_train, [length(X_test) 1]));


%2.select the top features

numFeaturesToSelect=[6,8,10,12];

% ReliefF feature selection
[ranking, ~] = relieff(X_train, Y_train, 10);  % 10 is the number of nearest neighbors used


%3.grid search



G2=[0.3,0.6,0.9];
grid_Search_Res = zeros(length(numFeaturesToSelect)*length(G2), 3); 

numberOfRound = 1;
epochs = 100;
errorGoal = 0;
stepSize = 0.01;
decreaseRate = 0.9;
increaseRate = 1.1;

index=1;
for numOfFeatures =numFeaturesToSelect
    featureIndices=ranking(1:numOfFeatures);
    X_train_selected=X_train(:, featureIndices);
    trainDataSelectedFeatures=[X_train_selected,Y_train];
   
   for radius = G2

         % Grid Search Section -> Cross-validation Subsection
           
           % to store the minimum validation for the current Influence
           % Range, Ra
           Folds_ValErrors = [0 0 0 0 0]; 
         
           % 5-fold cross-validation loop 

           %continue ther to 1.sperate to classes
            %train each fis in its class with Ra
            %get the combined fis and validate for the 5-fold
           for i=1:5 
                [X_trnData,X_valData,Y_trnData,Y_valData]=stratified_split(X_train_selected, Y_train, 0.20);
                
                class_labels = unique(Y_trnData);  % Get the unique class labels
                num_classes = length(class_labels);  % Count the number of unique classes
                %selectedFeatures = ranking(1:numFeaturesToSelect);
                fis=create_Fis(num_classes,X_trnData,Y_trnData,radius);



           

           [trainFis, trainError, ~, valFis, valError] = anfis([X_trnData,Y_trnData], fis, [epochs errorGoal stepSize decreaseRate increaseRate], [],[X_valData,Y_valData] );

             

            %eite bazv valdata mesa se anfisoption k bgazv kateutheain se
            %val set to error

            Folds_ValErrors(i) = min(valError); %kratame to min tvn erros ,logika apo to teluatio epoch
            
            numOfRules = max(size(fis.rule));
            
         
           end
        meanValError = mean(Folds_ValErrors);
        grid_Search_Res(index, 1) = numOfFeatures;  % Number of selected features
        grid_Search_Res(index, 2) = radius;         % Radius value
        grid_Search_Res(index, 3) = meanValError;    % Minimum validation error
        grid_Search_Res(index, 4)=numOfRules;
        index = index + 1;

   end
   
end

%inside grid search split in classes the train data and do sc in there
%give the initial anfis by yourself as before in dependent



save('gridSearchData.mat', 'grid_Search_Res');


%find best params
minErrors = grid_Search_Res(:, 3);
min_of_minErrors=min(minErrors);
idx = find(minErrors==min_of_minErrors);
minError_row = grid_Search_Res(idx, :);

bestNumOfFeatures= minError_row(1);
bestRadius = minError_row(2);
save('min_params.mat', 'minError_row');

%final model training

%split the 80% we used for hyperparameter tuning to 60% training 20%
%validation
best_features=ranking(1:bestNumOfFeatures);

X_train_bestfeatures=X_train(:,best_features); %pairnv apo 80% arxiko train ta features pou thelv

X_test_bestfeatures=X_test(:,best_features); %pairnv apo 20% arxiko test ta features pou thelv


[X_train_final_data,X_val_final_data,Y_train_final_data,Y_val_final_data]=stratified_split(X_train_bestfeatures,Y_train,0.2);


%generate inital fis mLKIA AYTO 


class_labels = unique(Y_train_final_data);  % Get the unique class labels
num_classes = length(class_labels);

finalFis=create_Fis(num_classes,X_train_final_data,Y_train_final_data,bestRadius);


%apo matlab doc

opt = anfisOptions('InitialFIS', finalFis, 'EpochNumber', 100);
opt.ValidationData =[X_val_final_data,Y_val_final_data];

[trainFis, trainError, ~, valFis, valError] = anfis([X_train_final_data, Y_train_final_data],opt);
trnData=[X_train_final_data, Y_train_final_data];
figure(1);
plotMFs(finalFis, size(trnData,2)-1); %size(trnData,2)-1 is the number of inputs to the system
sgtitle('Initial Fuzzy Sets');





%plot after training
figure(2);
plotMFs(valFis,size(trnData,2)-1); %based on valFis to ensure that the model generalizes well to new data and is not overfitted to the training data
sgtitle('Final Fuzzy Sets');

% Plot learning curves
figure(3);
plot([trainError valError],'LineWidth',2); grid on;
xlabel('# of Iterations'); ylabel('Error');
legend('Training Error','Validation Error');
title('ANFIS Hybrid Training - Validation');


%metrics
Y_pred=evalfis(X_test_bestfeatures ,valFis);
Y_pred=round(Y_pred); %to convert these continuous values into discrete class labels
for i=1:size(Y_pred,1)
    if Y_pred(i) < 1
        Y_pred(i) = 1;
    elseif Y_pred(i) > num_classes
        Y_pred(i) = num_classes;
    end
end
figure(4);


% Plot the actual values as spots (markers)
plot(Y_test, 'o', 'MarkerSize', 6, 'DisplayName', 'Actual Values', 'Color', 'b', 'MarkerEdgeColor', 'k', 'MarkerFaceColor', 'b');

hold on;  % Hold on to the current plot

% Plot the predicted values as spots (markers)
plot(Y_pred, 'x', 'MarkerSize', 6, 'DisplayName', 'Predicted Values', 'Color', 'r', 'MarkerEdgeColor', 'k', 'MarkerFaceColor', 'r');

% Add title and labels
title('Predictions vs Actual Values');
xlabel('Sample Index');
ylabel('Value');

% Show legend
legend('show');

% Enable grid for better visibility
grid on;

% Release the hold on the current plot
hold off;



% Compute confusion matrix
C = confusionmat(Y_test, Y_pred);

% Plot confusion matrix
figure(5);
confusionchart(C);
title('Error Matrix');

% Determine unique classes and number of samples
uniqueClasses = unique(Y_test);
numClasses = length(uniqueClasses);
numOfSamples = length(Y_test);

% Calculate Overall Accuracy (OA)
sumOfDiag = trace(C); % Sum of diagonal elements
OA = sumOfDiag / numOfSamples;

% Initialize Producer's Accuracy (PA) and User's Accuracy (UA) vectors
PA = zeros(numClasses, 1); % Producer's Accuracy
UA = zeros(numClasses, 1); % User's Accuracy

% Calculate PA and UA for each class
for i = 1:numClasses
    % True Positives (TP) for class i
    TP = C(i, i);
    
    % Total actual positives for class i (rows sum)
    totalActualPositives = sum(C(i, :));
    PA(i) = TP / totalActualPositives; % Producer's Accuracy for class i

    % Total predicted positives for class i (columns sum)
    totalPredictedPositives = sum(C(:, i));
    
    % Calculate User's Accuracy for class i
    if totalPredictedPositives > 0
        UA(i) = TP / totalPredictedPositives;
    else
        UA(i) = 0; % Handle case where no samples were predicted as class i
    end
end

% Display results
disp('Overall Accuracy:');
disp(OA);

disp('Producer''s Accuracy (PA):');
disp(PA);

disp('User''s Accuracy (UA):');
disp(UA);

trueC = sum(C, 2); % Sum of each row (actual class totals)
predictedC = sum(C, 1); % Sum of each column (predicted class totals)

% Expected Accuracy calculation
expectedAccuracy = sum(trueC .* predictedC') / (numOfSamples ^ 2);

% Compute Kappa Statistic (k)
k = (OA - expectedAccuracy) / (1 - expectedAccuracy);

% Display Kappa Statistic
disp(['Kappa Statistic (k): ', num2str(k)]);


function plotMFs(fis, num_in)
    num_rows = ceil(num_in / 2); % Two plots per row
    for i = 1:num_in
        subplot(num_rows, 2, i);
        plotmf(fis, 'input', i); % Plot membership functions for input i
        grid on; % Turn on the grid for better visualization
    end
end












function [X_train, X_test, Y_train, Y_test] = stratified_split(X, Y, test_ratio)
    % Combine X and Y into one dataset for easier stratification
    data = [X Y];

    % Use cvpartition for stratified splitting based on the labels in Y
    stratifiedPartition = cvpartition(Y, 'HoldOut', test_ratio);

    % Get training and testing indices
    trainIdx = training(stratifiedPartition);
    testIdx = test(stratifiedPartition);

    % Split the data according to these indices
    X_train = X(trainIdx, :);
    X_test = X(testIdx, :);
    Y_train = Y(trainIdx, :);
    Y_test = Y(testIdx, :);
end


function fis=create_Fis(num_classes,X_trnData,Y_trnData,radius)
%selectedFeatures=ranking(1:numOfFeatures);

trnData = [X_trnData, Y_trnData];
class_labels = unique(Y_trnData);
    
    % Initialize cluster centers and sigma values
    cluster_centers = cell(num_classes, 1);
    sigma_values = cell(num_classes, 1);
% Subtractive Clustering for each class
% Perform Subtractive Clustering for each class
for i = 1:num_classes
    class_idx = class_labels(i);  % Get the class label
    class_data = trnData(trnData(:, end) == class_idx, :);  % Get the data for this class
    
    % Perform subtractive clustering on this class
    [c, sig] = subclust(class_data, radius);
    
    % Store cluster centers and sigma values
    cluster_centers{i} = c;
    sigma_values{i} = sig;
end



fis = sugfis;


num_inputs = size(trnData, 2) - 1;  % Subtract 1 because the last column is the output

% Create and add input variables dynamically
for i = 1:num_inputs
    input_name = ['in' num2str(i)];  % Dynamically generate the input name, e.g., 'in1', 'in2', ...
    fis = addInput(fis,[0,1],"Name",input_name);  % Add the input variable to the FIS
end

fis=addOutput(fis,[0,1],'Name','out');




for i = 1:num_inputs
    input_name = ['in' num2str(i)];  % Dynamic input name like 'in1', 'in2', ...
    for j = 1:num_classes
        centers = cluster_centers{j};  % Get cluster centers for class j
        sigma = sigma_values{j};       % Get sigma values for class j
        
        for k = 1:size(centers, 1)     % Iterate over each cluster
            center_value = centers(k, i);  % Get the center for input i in cluster k
            sigma_value = sigma(i);        % Get the sigma for input i
            
            % Add Gaussian membership function for input i
            fis = addMF(fis, input_name, "gaussmf", [sigma_value center_value]);
        end
    end
end

num_rules = sum(cellfun(@(x) size(x, 1), cluster_centers));


params = [];
for j = 1:num_classes
    num_clusters = size(cluster_centers{j}, 1);
    % Assign the class index (or any desired value) for the output
    params = [params, repmat(class_labels(j), 1, num_clusters)];  
end

% Add constant membership functions to the output based on params
for i = 1:num_rules
    fis = addMF(fis, 'out', 'constant', params(i));  % Add MFs to output
end




%Add FIS Rule Base
ruleList=zeros(num_rules,size(trnData,2));
for i=1:size(ruleList,1)
    ruleList(i,:)=i;
end
ruleList=[ruleList ones(num_rules,2)]; %Gia ta typika poy xreiazetai meta
fis=addrule(fis,ruleList);





end