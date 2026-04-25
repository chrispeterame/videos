class ExcelDataProcessor {
    constructor() {
        this.data = null;
        this.columns = [];
        this.studentIdCol = null;
        this.studentNameCol = null;
        this.scoreColumns = [];
    }
    
    loadExcel(workbook) {
        try {
            const firstSheetName = workbook.SheetNames[0];
            const worksheet = workbook.Sheets[firstSheetName];
            
            this.data = XLSX.utils.sheet_to_json(worksheet, { header: 1 });
            
            if (this.data.length < 2) {
                return { success: false, message: "Excel文件数据不足" };
            }
            
            this.columns = this.data[0];
            
            return { success: true, message: "文件加载成功" };
        } catch (error) {
            return { success: false, message: `文件加载失败: ${error.message}` };
        }
    }
    
    identifyColumns() {
        if (!this.data || this.data.length < 2) {
            return {
                idColumns: [],
                nameColumns: [],
                scoreColumns: [],
                otherColumns: []
            };
        }
        
        const result = {
            idColumns: [],
            nameColumns: [],
            scoreColumns: [],
            otherColumns: []
        };
        
        const idKeywords = ['学号', 'student id', 'student_id', 'id', '编号'];
        const nameKeywords = ['姓名', '学生姓名', 'name', 'student name', 'student_name'];
        
        for (let colIndex = 0; colIndex < this.columns.length; colIndex++) {
            const col = this.columns[colIndex];
            const colLower = String(col).toLowerCase();
            
            if (idKeywords.some(keyword => colLower.includes(keyword))) {
                result.idColumns.push(col);
            }
            else if (nameKeywords.some(keyword => colLower.includes(keyword))) {
                result.nameColumns.push(col);
            }
            else {
                if (this.isNumericColumn(colIndex)) {
                    result.scoreColumns.push(col);
                } else {
                    result.otherColumns.push(col);
                }
            }
        }
        
        return result;
    }
    
    isNumericColumn(colIndex) {
        if (!this.data || this.data.length < 2) {
            return false;
        }
        
        let numericCount = 0;
        let validCount = 0;
        
        for (let rowIndex = 1; rowIndex < this.data.length; rowIndex++) {
            const value = this.data[rowIndex][colIndex];
            
            if (value === undefined || value === null || value === '') {
                continue;
            }
            
            validCount++;
            
            const num = Number(value);
            if (!isNaN(num) && isFinite(num)) {
                numericCount++;
            }
        }
        
        return validCount > 0 && (numericCount / validCount) > 0.5;
    }
    
    setColumns(studentIdCol, studentNameCol, scoreColumns) {
        this.studentIdCol = studentIdCol || null;
        this.studentNameCol = studentNameCol || null;
        this.scoreColumns = scoreColumns || [];
    }
    
    getColumnIndex(colName) {
        const normalizedColName = String(colName).trim().toLowerCase();
        
        for (let i = 0; i < this.columns.length; i++) {
            const normalizedColumn = String(this.columns[i]).trim().toLowerCase();
            if (normalizedColumn === normalizedColName) {
                return i;
            }
        }
        
        return -1;
    }
    
    getRawData() {
        return this.data;
    }
    
    getColumns() {
        return this.columns;
    }
    
    calculateAverageScores() {
        if (!this.data || this.data.length < 2 || this.scoreColumns.length === 0) {
            return [];
        }
        
        const results = [];
        const scoreColumnIndices = this.scoreColumns.map(col => this.getColumnIndex(col));
        const studentIdIndex = this.studentIdCol ? this.getColumnIndex(this.studentIdCol) : -1;
        const studentNameIndex = this.studentNameCol ? this.getColumnIndex(this.studentNameCol) : -1;
        
        for (let rowIndex = 1; rowIndex < this.data.length; rowIndex++) {
            const row = this.data[rowIndex];
            const scores = [];
            
            for (const colIndex of scoreColumnIndices) {
                if (colIndex !== -1) {
                    const value = row[colIndex];
                    const num = Number(value);
                    if (!isNaN(num) && isFinite(num)) {
                        scores.push(num);
                    } else {
                        scores.push(0);
                    }
                } else {
                    scores.push(0);
                }
            }
            
            let avg;
            if (scores.length === 0) {
                avg = 0;
            } else {
                avg = scores.reduce((sum, score) => sum + score, 0) / scores.length;
            }
            
            const result = {
                平均成绩: parseFloat(avg.toFixed(2))
            };
            
            if (studentNameIndex !== -1) {
                result.姓名 = row[studentNameIndex];
            }
            
            if (studentIdIndex !== -1) {
                result.学号 = row[studentIdIndex];
            }
            
            results.push(result);
        }
        
        return results;
    }
    
    detectAbnormalStudents(zeroThreshold = 3) {
        if (!this.data || this.data.length < 2 || this.scoreColumns.length === 0) {
            return {
                count: 0,
                students: []
            };
        }
        
        const abnormalStudents = [];
        const scoreColumnIndices = this.scoreColumns.map(col => this.getColumnIndex(col));
        const studentIdIndex = this.studentIdCol ? this.getColumnIndex(this.studentIdCol) : -1;
        const studentNameIndex = this.studentNameCol ? this.getColumnIndex(this.studentNameCol) : -1;
        
        for (let rowIndex = 1; rowIndex < this.data.length; rowIndex++) {
            const row = this.data[rowIndex];
            let zeroCount = 0;
            
            for (const colIndex of scoreColumnIndices) {
                if (colIndex !== -1) {
                    const value = row[colIndex];
                    const num = Number(value);
                    if ((!isNaN(num) && isFinite(num) && num === 0) || isNaN(num) || !isFinite(num) || value === '' || value === null || value === undefined) {
                        zeroCount++;
                    }
                } else {
                    zeroCount++;
                }
            }
            
            if (zeroCount >= zeroThreshold) {
                const student = {
                    状态: '异常',
                    '0分次数': zeroCount
                };
                
                if (studentIdIndex !== -1) {
                    student.学号 = row[studentIdIndex];
                }
                
                if (studentNameIndex !== -1) {
                    student.姓名 = row[studentNameIndex];
                }
                
                for (let i = 0; i < this.scoreColumns.length; i++) {
                    const colIndex = scoreColumnIndices[i];
                    if (colIndex !== -1) {
                        student[this.scoreColumns[i]] = row[colIndex];
                    }
                }
                
                abnormalStudents.push(student);
            }
        }
        
        return {
            count: abnormalStudents.length,
            students: abnormalStudents
        };
    }
    
    calculateLowScoreRatio(lowScoreThreshold = 60.0) {
        if (!this.data || this.data.length < 2 || this.scoreColumns.length === 0) {
            return null;
        }
        
        const avgScores = this.calculateAverageScores();
        const lowScoreStudents = [];
        
        for (const student of avgScores) {
            if (student.平均成绩 < lowScoreThreshold) {
                lowScoreStudents.push(student);
            }
        }
        
        return {
            low_score_count: lowScoreStudents.length,
            total_count: avgScores.length,
            low_score_ratio: parseFloat(((lowScoreStudents.length / avgScores.length) * 100).toFixed(2)),
            low_score_threshold: lowScoreThreshold,
            low_score_students: lowScoreStudents
        };
    }
    
    calculateAboveScoreRatio(targetScore) {
        if (!this.data || this.data.length < 2 || this.scoreColumns.length === 0) {
            return null;
        }
        
        const avgScores = this.calculateAverageScores();
        const aboveStudents = [];
        
        for (const student of avgScores) {
            if (student.平均成绩 >= targetScore) {
                aboveStudents.push(student);
            }
        }
        
        return {
            above_count: aboveStudents.length,
            total_count: avgScores.length,
            above_ratio: parseFloat(((aboveStudents.length / avgScores.length) * 100).toFixed(2)),
            target_score: targetScore,
            above_students: aboveStudents
        };
    }
    
    getScoreDistribution() {
        if (!this.data || this.data.length < 2 || this.scoreColumns.length === 0) {
            return null;
        }
        
        const avgScores = this.calculateAverageScores().map(s => s.平均成绩);
        
        if (avgScores.length === 0) {
            return null;
        }
        
        const bins = [0, 60, 70, 80, 90, 101];
        const labels = ['不及格(0-59)', '及格(60-69)', '中等(70-79)', '良好(80-89)', '优秀(90-100)'];
        const distribution = {};
        const distributionPercent = {};
        
        for (const label of labels) {
            distribution[label] = 0;
        }
        
        for (const score of avgScores) {
            for (let i = 0; i < bins.length - 1; i++) {
                if (score >= bins[i] && score < bins[i + 1]) {
                    distribution[labels[i]]++;
                    break;
                }
            }
        }
        
        for (const label of labels) {
            distributionPercent[label] = parseFloat(((distribution[label] / avgScores.length) * 100).toFixed(2));
        }
        
        const mean = avgScores.reduce((sum, score) => sum + score, 0) / avgScores.length;
        const sorted = [...avgScores].sort((a, b) => a - b);
        const median = avgScores.length % 2 === 0
            ? (sorted[avgScores.length / 2 - 1] + sorted[avgScores.length / 2]) / 2
            : sorted[Math.floor(avgScores.length / 2)];
        
        const variance = avgScores.reduce((sum, score) => sum + Math.pow(score - mean, 2), 0) / avgScores.length;
        const std = Math.sqrt(variance);
        
        return {
            distribution: distribution,
            distribution_percent: distributionPercent,
            mean: parseFloat(mean.toFixed(2)),
            median: parseFloat(median.toFixed(2)),
            std: parseFloat(std.toFixed(2)),
            min: Math.min(...avgScores),
            max: Math.max(...avgScores)
        };
    }
}
