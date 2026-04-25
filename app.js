const processor = new ExcelDataProcessor();
let histogramChart = null;
let boxChart = null;
let pieChart = null;

document.addEventListener('DOMContentLoaded', function() {
    const fileInput = document.getElementById('fileInput');
    const confirmColumns = document.getElementById('confirmColumns');
    const zeroThreshold = document.getElementById('zeroThreshold');
    const lowScoreThreshold = document.getElementById('lowScoreThreshold');
    const queryButton = document.getElementById('queryButton');
    
    fileInput.addEventListener('change', handleFileUpload);
    confirmColumns.addEventListener('click', handleColumnConfirmation);
    
    zeroThreshold.addEventListener('input', function() {
        document.getElementById('zeroThresholdValue').textContent = this.value;
        if (processor.scoreColumns.length > 0) {
            updateAbnormalStudents();
        }
    });
    
    lowScoreThreshold.addEventListener('input', function() {
        document.getElementById('lowScoreThresholdValue').textContent = this.value;
        if (processor.scoreColumns.length > 0) {
            updateLowScoreStudents();
        }
    });
    
    queryButton.addEventListener('click', handleQuery);
});

function handleFileUpload(event) {
    const file = event.target.files[0];
    if (!file) return;
    
    const reader = new FileReader();
    
    reader.onload = function(e) {
        try {
            const data = new Uint8Array(e.target.result);
            const workbook = XLSX.read(data, { type: 'array' });
            
            const result = processor.loadExcel(workbook);
            
            if (result.success) {
                showSuccessMessage('✅ 文件加载成功！');
                setupColumnSelection();
            } else {
                showErrorMessage('❌ ' + result.message);
            }
        } catch (error) {
            showErrorMessage('❌ 文件解析失败：' + error.message);
        }
    };
    
    reader.readAsArrayBuffer(file);
}

function setupColumnSelection() {
    const columns = processor.getColumns();
    const identified = processor.identifyColumns();
    
    const studentIdCol = document.getElementById('studentIdCol');
    const studentNameCol = document.getElementById('studentNameCol');
    const scoreColumnsContainer = document.getElementById('scoreColumns');
    
    studentIdCol.innerHTML = '<option value="">无</option>';
    studentNameCol.innerHTML = '<option value="">无</option>';
    scoreColumnsContainer.innerHTML = '';
    
    for (const col of columns) {
        const option1 = document.createElement('option');
        option1.value = col;
        option1.textContent = col;
        if (identified.idColumns.includes(col)) {
            option1.selected = true;
        }
        studentIdCol.appendChild(option1);
        
        const option2 = document.createElement('option');
        option2.value = col;
        option2.textContent = col;
        if (identified.nameColumns.includes(col)) {
            option2.selected = true;
        }
        studentNameCol.appendChild(option2);
    }
    
    for (const col of columns) {
        const checkboxItem = document.createElement('div');
        checkboxItem.className = 'checkbox-item';
        if (identified.scoreColumns.includes(col)) {
            checkboxItem.classList.add('selected');
        }
        
        const checkbox = document.createElement('input');
        checkbox.type = 'checkbox';
        checkbox.value = col;
        checkbox.id = 'score-' + col;
        if (identified.scoreColumns.includes(col)) {
            checkbox.checked = true;
        }
        
        const label = document.createElement('label');
        label.htmlFor = 'score-' + col;
        label.textContent = col;
        
        checkboxItem.appendChild(checkbox);
        checkboxItem.appendChild(label);
        
        checkboxItem.addEventListener('click', function(e) {
            if (e.target !== checkbox) {
                checkbox.checked = !checkbox.checked;
            }
            checkboxItem.classList.toggle('selected', checkbox.checked);
        });
        
        scoreColumnsContainer.appendChild(checkboxItem);
    }
    
    document.getElementById('column-selection').classList.remove('hidden');
}

function handleColumnConfirmation() {
    const studentIdCol = document.getElementById('studentIdCol').value;
    const studentNameCol = document.getElementById('studentNameCol').value;
    
    const scoreCheckboxes = document.querySelectorAll('#scoreColumns input[type="checkbox"]:checked');
    const scoreColumns = Array.from(scoreCheckboxes).map(cb => cb.value);
    
    if (scoreColumns.length === 0) {
        showErrorMessage('❌ 请至少选择一列成绩列！');
        return;
    }
    
    processor.setColumns(studentIdCol, studentNameCol, scoreColumns);
    
    showSuccessMessage('✅ 列选择已确认！');
    
    document.getElementById('welcome-section').classList.add('hidden');
    document.getElementById('analysis-results').classList.remove('hidden');
    
    displayResults();
}

function displayResults() {
    displayRawData();
    displayAverageScores();
    updateAbnormalStudents();
    updateLowScoreStudents();
    displayScoreDistribution();
}

function displayRawData() {
    const data = processor.getRawData();
    const columns = processor.getColumns();
    
    const table = document.getElementById('rawDataTable');
    const thead = table.querySelector('thead');
    const tbody = table.querySelector('tbody');
    
    thead.innerHTML = '<tr>' + columns.map(col => '<th>' + col + '</th>').join('') + '</tr>';
    
    tbody.innerHTML = '';
    const displayRows = Math.min(data.length - 1, 20);
    
    for (let i = 1; i <= displayRows; i++) {
        const row = data[i];
        const tr = document.createElement('tr');
        tr.innerHTML = columns.map((_, idx) => '<td>' + (row[idx] !== undefined ? row[idx] : '') + '</td>').join('');
        tbody.appendChild(tr);
    }
    
    if (data.length > 21) {
        const tr = document.createElement('tr');
        tr.innerHTML = '<td colspan="' + columns.length + '" style="text-align: center; color: #6c757d;">... 还有 ' + (data.length - 21) + ' 行数据</td>';
        tbody.appendChild(tr);
    }
    
    document.getElementById('dataStats').textContent = '共 ' + (data.length - 1) + ' 条记录，' + columns.length + ' 列';
}

function displayAverageScores() {
    const avgScores = processor.calculateAverageScores();
    
    if (avgScores.length === 0) {
        return;
    }
    
    const table = document.getElementById('avgScoresTable');
    const thead = table.querySelector('thead');
    const tbody = table.querySelector('tbody');
    
    const columns = [];
    if (avgScores[0].hasOwnProperty('学号')) columns.push('学号');
    if (avgScores[0].hasOwnProperty('姓名')) columns.push('姓名');
    columns.push('平均成绩');
    
    thead.innerHTML = '<tr>' + columns.map(col => '<th>' + col + '</th>').join('') + '</tr>';
    
    tbody.innerHTML = '';
    const displayRows = Math.min(avgScores.length, 20);
    
    for (let i = 0; i < displayRows; i++) {
        const row = avgScores[i];
        const tr = document.createElement('tr');
        tr.innerHTML = columns.map(col => '<td>' + (row[col] !== undefined ? row[col] : '') + '</td>').join('');
        tbody.appendChild(tr);
    }
    
    if (avgScores.length > 20) {
        const tr = document.createElement('tr');
        tr.innerHTML = '<td colspan="' + columns.length + '" style="text-align: center; color: #6c757d;">... 还有 ' + (avgScores.length - 20) + ' 行数据</td>';
        tbody.appendChild(tr);
    }
    
    const scores = avgScores.map(s => s.平均成绩);
    const mean = scores.reduce((sum, s) => sum + s, 0) / scores.length;
    const sorted = [...scores].sort((a, b) => a - b);
    const median = scores.length % 2 === 0
        ? (sorted[scores.length / 2 - 1] + sorted[scores.length / 2]) / 2
        : sorted[Math.floor(scores.length / 2)];
    const max = Math.max(...scores);
    const min = Math.min(...scores);
    
    document.getElementById('meanScore').textContent = mean.toFixed(2);
    document.getElementById('medianScore').textContent = median.toFixed(2);
    document.getElementById('maxScore').textContent = max.toFixed(2);
    document.getElementById('minScore').textContent = min.toFixed(2);
    
    renderHistogram(scores);
    renderBoxChart(scores);
}

function renderHistogram(scores) {
    const ctx = document.getElementById('histogramChart').getContext('2d');
    
    if (histogramChart) {
        histogramChart.destroy();
    }
    
    const bins = [];
    const binSize = 5;
    const minScore = Math.floor(Math.min(...scores) / binSize) * binSize;
    const maxScore = Math.ceil(Math.max(...scores) / binSize) * binSize;
    
    for (let i = minScore; i < maxScore; i += binSize) {
        bins.push({
            label: `${i}-${i + binSize}`,
            count: scores.filter(s => s >= i && s < i + binSize).length
        });
    }
    
    histogramChart = new Chart(ctx, {
        type: 'bar',
        data: {
            labels: bins.map(b => b.label),
            datasets: [{
                label: '人数',
                data: bins.map(b => b.count),
                backgroundColor: 'rgba(31, 119, 180, 0.7)',
                borderColor: 'rgba(31, 119, 180, 1)',
                borderWidth: 1
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            plugins: {
                title: {
                    display: true,
                    text: '平均成绩分布直方图',
                    font: { size: 16 }
                },
                legend: {
                    display: false
                }
            },
            scales: {
                y: {
                    beginAtZero: true,
                    title: {
                        display: true,
                        text: '人数'
                    }
                },
                x: {
                    title: {
                        display: true,
                        text: '分数区间'
                    }
                }
            }
        }
    });
}

function renderBoxChart(scores) {
    const ctx = document.getElementById('boxChart').getContext('2d');
    
    if (boxChart) {
        boxChart.destroy();
    }
    
    const sorted = [...scores].sort((a, b) => a - b);
    const min = Math.min(...scores);
    const max = Math.max(...scores);
    const q1 = sorted[Math.floor(sorted.length * 0.25)];
    const median = sorted.length % 2 === 0
        ? (sorted[sorted.length / 2 - 1] + sorted[sorted.length / 2]) / 2
        : sorted[Math.floor(sorted.length / 2)];
    const q3 = sorted[Math.floor(sorted.length * 0.75)];
    
    boxChart = new Chart(ctx, {
        type: 'bar',
        data: {
            labels: ['平均成绩'],
            datasets: [
                {
                    label: '最小值',
                    data: [q1 - min],
                    backgroundColor: 'rgba(44, 160, 44, 0.3)',
                    stack: 'stack0'
                },
                {
                    label: 'Q1',
                    data: [median - q1],
                    backgroundColor: 'rgba(44, 160, 44, 0.6)',
                    stack: 'stack0'
                },
                {
                    label: '中位数',
                    data: [q3 - median],
                    backgroundColor: 'rgba(44, 160, 44, 0.8)',
                    stack: 'stack0'
                },
                {
                    label: 'Q3',
                    data: [max - q3],
                    backgroundColor: 'rgba(44, 160, 44, 0.3)',
                    stack: 'stack0'
                }
            ]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            indexAxis: 'y',
            plugins: {
                title: {
                    display: true,
                    text: '平均成绩箱线图 (示意)',
                    font: { size: 16 }
                },
                tooltip: {
                    callbacks: {
                        label: function(context) {
                            if (context.datasetIndex === 0) return `最小值: ${min.toFixed(2)}`;
                            if (context.datasetIndex === 1) return `Q1: ${q1.toFixed(2)}`;
                            if (context.datasetIndex === 2) return `中位数: ${median.toFixed(2)}`;
                            if (context.datasetIndex === 3) return `最大值: ${max.toFixed(2)}`;
                            return context.dataset.label;
                        }
                    }
                }
            },
            scales: {
                x: {
                    stacked: true,
                    title: {
                        display: true,
                        text: '分数'
                    }
                },
                y: {
                    stacked: true
                }
            }
        }
    });
}

function updateAbnormalStudents() {
    const zeroThreshold = parseInt(document.getElementById('zeroThreshold').value);
    const result = processor.detectAbnormalStudents(zeroThreshold);
    
    const avgScores = processor.calculateAverageScores();
    const totalStudents = avgScores.length;
    const abnormalRatio = totalStudents > 0 ? (result.count / totalStudents * 100) : 0;
    
    const countElement = document.getElementById('abnormalCount');
    const ratioElement = document.getElementById('abnormalRatio');
    
    countElement.textContent = result.count;
    countElement.style.color = result.count > 0 ? '#dc3545' : '#28a745';
    
    ratioElement.textContent = abnormalRatio.toFixed(2) + '%';
    ratioElement.style.color = abnormalRatio > 0 ? '#dc3545' : '#28a745';
    
    const messageContainer = document.getElementById('abnormalStudentsMessage');
    const tableContainer = document.getElementById('abnormalStudentsTableContainer');
    
    if (result.count > 0) {
        messageContainer.innerHTML = '<div class="warning-card">⚠️ 以下学生被标记为异常学生（' + zeroThreshold + '次及以上0分）</div>';
        tableContainer.classList.remove('hidden');
        
        const table = document.getElementById('abnormalStudentsTable');
        const thead = table.querySelector('thead');
        const tbody = table.querySelector('tbody');
        
        const columns = [];
        if (result.students[0].hasOwnProperty('学号')) columns.push('学号');
        if (result.students[0].hasOwnProperty('姓名')) columns.push('姓名');
        
        for (const col of processor.scoreColumns) {
            if (result.students[0].hasOwnProperty(col)) {
                columns.push(col);
            }
        }
        
        columns.push('0分次数', '状态');
        
        thead.innerHTML = '<tr>' + columns.map(col => '<th>' + col + '</th>').join('') + '</tr>';
        
        tbody.innerHTML = '';
        for (const student of result.students) {
            const tr = document.createElement('tr');
            tr.innerHTML = columns.map(col => '<td>' + (student[col] !== undefined ? student[col] : '') + '</td>').join('');
            tbody.appendChild(tr);
        }
    } else {
        messageContainer.innerHTML = '<div class="success-card">✅ 没有发现异常学生</div>';
        tableContainer.classList.add('hidden');
    }
}

function updateLowScoreStudents() {
    const lowScoreThreshold = parseFloat(document.getElementById('lowScoreThreshold').value);
    const result = processor.calculateLowScoreRatio(lowScoreThreshold);
    
    if (!result) return;
    
    document.getElementById('lowScoreCount').textContent = result.low_score_count;
    document.getElementById('totalStudents').textContent = result.total_count;
    
    const ratioElement = document.getElementById('lowScoreRatio');
    ratioElement.textContent = result.low_score_ratio + '%';
    
    if (result.low_score_ratio > 30) {
        ratioElement.style.color = '#dc3545';
    } else if (result.low_score_ratio > 10) {
        ratioElement.style.color = '#ffc107';
    } else {
        ratioElement.style.color = '#28a745';
    }
    
    const tableContainer = document.getElementById('lowScoreStudentsTableContainer');
    
    if (result.low_score_count > 0) {
        tableContainer.classList.remove('hidden');
        
        const table = document.getElementById('lowScoreStudentsTable');
        const thead = table.querySelector('thead');
        const tbody = table.querySelector('tbody');
        
        const columns = [];
        if (result.low_score_students[0].hasOwnProperty('学号')) columns.push('学号');
        if (result.low_score_students[0].hasOwnProperty('姓名')) columns.push('姓名');
        columns.push('平均成绩');
        
        thead.innerHTML = '<tr>' + columns.map(col => '<th>' + col + '</th>').join('') + '</tr>';
        
        tbody.innerHTML = '';
        for (const student of result.low_score_students) {
            const tr = document.createElement('tr');
            tr.innerHTML = columns.map(col => '<td>' + (student[col] !== undefined ? student[col] : '') + '</td>').join('');
            tbody.appendChild(tr);
        }
    } else {
        tableContainer.classList.add('hidden');
    }
}

function displayScoreDistribution() {
    const distribution = processor.getScoreDistribution();
    
    if (!distribution) return;
    
    document.getElementById('distMean').textContent = distribution.mean;
    document.getElementById('distMedian').textContent = distribution.median;
    document.getElementById('distStd').textContent = distribution.std;
    document.getElementById('distMin').textContent = distribution.min;
    document.getElementById('distMax').textContent = distribution.max;
    
    const table = document.getElementById('distributionTable').querySelector('tbody');
    table.innerHTML = '';
    
    for (const [grade, count] of Object.entries(distribution.distribution)) {
        const tr = document.createElement('tr');
        tr.innerHTML = '<td>' + grade + '</td>' +
                       '<td>' + count + '</td>' +
                       '<td>' + distribution.distribution_percent[grade] + '</td>';
        table.appendChild(tr);
    }
    
    renderPieChart(distribution);
}

function renderPieChart(distribution) {
    const ctx = document.getElementById('pieChart').getContext('2d');
    
    if (pieChart) {
        pieChart.destroy();
    }
    
    const labels = Object.keys(distribution.distribution);
    const values = Object.values(distribution.distribution);
    
    const colors = [
        'rgba(255, 99, 132, 0.7)',
        'rgba(255, 159, 64, 0.7)',
        'rgba(255, 205, 86, 0.7)',
        'rgba(75, 192, 192, 0.7)',
        'rgba(54, 162, 235, 0.7)'
    ];
    
    pieChart = new Chart(ctx, {
        type: 'pie',
        data: {
            labels: labels,
            datasets: [{
                data: values,
                backgroundColor: colors.slice(0, labels.length),
                borderColor: colors.slice(0, labels.length).map(c => c.replace('0.7', '1')),
                borderWidth: 1
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            plugins: {
                title: {
                    display: true,
                    text: '成绩等级分布',
                    font: { size: 16 }
                },
                legend: {
                    position: 'right'
                }
            }
        }
    });
}

function handleQuery() {
    const targetScore = parseFloat(document.getElementById('targetScore').value);
    
    if (isNaN(targetScore) || targetScore < 0 || targetScore > 100) {
        showErrorMessage('❌ 请输入0-100之间的有效分数！');
        return;
    }
    
    const result = processor.calculateAboveScoreRatio(targetScore);
    
    if (!result) return;
    
    document.getElementById('targetScoreLabel').textContent = targetScore;
    document.getElementById('targetScoreLabel2').textContent = targetScore;
    document.getElementById('targetScoreLabel3').textContent = targetScore;
    
    document.getElementById('aboveCount').textContent = result.above_count;
    document.getElementById('aboveTotal').textContent = result.total_count;
    
    const ratioElement = document.getElementById('aboveRatio');
    ratioElement.textContent = result.above_ratio + '%';
    
    if (result.above_ratio > 50) {
        ratioElement.style.color = '#28a745';
    } else if (result.above_ratio > 20) {
        ratioElement.style.color = '#ffc107';
    } else {
        ratioElement.style.color = '#dc3545';
    }
    
    document.getElementById('queryResults').classList.remove('hidden');
    
    const tableContainer = document.getElementById('aboveStudentsTableContainer');
    
    if (result.above_count > 0) {
        tableContainer.classList.remove('hidden');
        
        const table = document.getElementById('aboveStudentsTable');
        const thead = table.querySelector('thead');
        const tbody = table.querySelector('tbody');
        
        const columns = [];
        if (result.above_students[0].hasOwnProperty('学号')) columns.push('学号');
        if (result.above_students[0].hasOwnProperty('姓名')) columns.push('姓名');
        columns.push('平均成绩');
        
        thead.innerHTML = '<tr>' + columns.map(col => '<th>' + col + '</th>').join('') + '</tr>';
        
        tbody.innerHTML = '';
        for (const student of result.above_students) {
            const tr = document.createElement('tr');
            tr.innerHTML = columns.map(col => '<td>' + (student[col] !== undefined ? student[col] : '') + '</td>').join('');
            tbody.appendChild(tr);
        }
    } else {
        tableContainer.classList.add('hidden');
    }
}

function showSuccessMessage(message) {
    const successCard = document.createElement('div');
    successCard.className = 'success-card';
    successCard.textContent = message;
    successCard.style.position = 'fixed';
    successCard.style.top = '20px';
    successCard.style.right = '20px';
    successCard.style.zIndex = '9999';
    successCard.style.maxWidth = '400px';
    
    document.body.appendChild(successCard);
    
    setTimeout(() => {
        successCard.remove();
    }, 3000);
}

function showErrorMessage(message) {
    const errorCard = document.createElement('div');
    errorCard.className = 'error-card';
    errorCard.textContent = message;
    errorCard.style.position = 'fixed';
    errorCard.style.top = '20px';
    errorCard.style.right = '20px';
    errorCard.style.zIndex = '9999';
    errorCard.style.maxWidth = '400px';
    
    document.body.appendChild(errorCard);
    
    setTimeout(() => {
        errorCard.remove();
    }, 3000);
}
