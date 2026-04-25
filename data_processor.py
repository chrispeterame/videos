import pandas as pd
import numpy as np
from typing import Dict, List, Tuple, Optional


class ExcelDataProcessor:
    """Excel学生成绩数据处理器"""
    
    def __init__(self):
        self.df = None
        self.student_id_col = None
        self.student_name_col = None
        self.score_columns = []
    
    def load_excel(self, file_path: str) -> Tuple[bool, str]:
        """
        加载Excel文件
        
        Args:
            file_path: Excel文件路径
            
        Returns:
            (是否成功, 错误信息)
        """
        try:
            self.df = pd.read_excel(file_path, engine='openpyxl')
            return True, "文件加载成功"
        except Exception as e:
            return False, f"文件加载失败: {str(e)}"
    
    def identify_columns(self) -> Dict[str, List[str]]:
        """
        自动识别DataFrame中的列类型
        
        Returns:
            包含各类列名的字典
        """
        if self.df is None:
            return {}
        
        columns = list(self.df.columns)
        result = {
            'id_columns': [],
            'name_columns': [],
            'score_columns': [],
            'other_columns': []
        }
        
        for col in columns:
            col_lower = col.lower()
            col_str = str(col).lower()
            
            # 识别学号列
            if any(keyword in col_str for keyword in ['学号', '学号', 'student id', 'student_id', 'id', '编号']):
                result['id_columns'].append(col)
            # 识别姓名列
            elif any(keyword in col_str for keyword in ['姓名', '学生姓名', 'name', 'student name', 'student_name']):
                result['name_columns'].append(col)
            # 识别成绩列
            else:
                # 检查列的数据类型是否为数值型
                if pd.api.types.is_numeric_dtype(self.df[col]):
                    result['score_columns'].append(col)
                else:
                    # 尝试转换为数值型
                    try:
                        converted = pd.to_numeric(self.df[col], errors='coerce')
                        if converted.notna().sum() > 0:
                            result['score_columns'].append(col)
                        else:
                            result['other_columns'].append(col)
                    except:
                        result['other_columns'].append(col)
        
        return result
    
    def set_columns(self, student_id_col: Optional[str], student_name_col: Optional[str], 
                   score_columns: List[str]) -> None:
        """
        设置用于分析的列
        
        Args:
            student_id_col: 学号列名
            student_name_col: 姓名列名
            score_columns: 成绩列名列表
        """
        self.student_id_col = student_id_col
        self.student_name_col = student_name_col
        self.score_columns = score_columns
        
        # 确保成绩列是数值型
        if self.df is not None and self.score_columns:
            for col in self.score_columns:
                self.df[col] = pd.to_numeric(self.df[col], errors='coerce')
    
    def calculate_average_scores(self) -> pd.Series:
        """
        计算每位学生的平均成绩
        注意：空值和非数值将被视为0分处理（没交作业视为0分）
        
        Returns:
            包含学生平均成绩的Series
        """
        if self.df is None or not self.score_columns:
            return pd.Series()
        
        # 将NaN值填充为0（没交作业视为0分）
        filled_df = self.df[self.score_columns].fillna(0)
        
        # 计算每行的平均成绩
        avg_scores = filled_df.mean(axis=1)
        
        # 构建结果，包含学生信息
        result_data = {}
        if self.student_name_col:
            result_data['姓名'] = self.df[self.student_name_col]
        if self.student_id_col:
            result_data['学号'] = self.df[self.student_id_col]
        result_data['平均成绩'] = avg_scores.round(2)
        
        return pd.DataFrame(result_data)
    
    def detect_abnormal_students(self, zero_threshold: int = 3) -> Tuple[int, pd.DataFrame]:
        """
        检测异常学生（3次及以上0分）
        注意：空值和非数值将被视为0分处理（没交作业视为0分）
        
        Args:
            zero_threshold: 0分次数阈值，默认为3
            
        Returns:
            (异常学生数量, 异常学生详细信息DataFrame)
        """
        if self.df is None or not self.score_columns:
            return 0, pd.DataFrame()
        
        # 将NaN值填充为0（没交作业视为0分），然后统计0分次数
        filled_df = self.df[self.score_columns].fillna(0)
        zero_counts = (filled_df == 0).sum(axis=1)
        
        # 找出异常学生
        abnormal_mask = zero_counts >= zero_threshold
        abnormal_students = self.df[abnormal_mask].copy()
        
        # 添加0分次数和异常标记
        abnormal_students['0分次数'] = zero_counts[abnormal_mask]
        abnormal_students['状态'] = '异常'
        
        # 整理结果列
        result_columns = []
        if self.student_id_col:
            result_columns.append(self.student_id_col)
        if self.student_name_col:
            result_columns.append(self.student_name_col)
        result_columns.extend(self.score_columns)
        result_columns.extend(['0分次数', '状态'])
        
        # 确保所有列都存在
        result_columns = [col for col in result_columns if col in abnormal_students.columns]
        
        return abnormal_students.shape[0], abnormal_students[result_columns]
    
    def calculate_low_score_ratio(self, low_score_threshold: float = 60.0) -> Dict:
        """
        计算低分学生占比
        
        Args:
            low_score_threshold: 低分阈值，默认为60分
            
        Returns:
            包含低分统计信息的字典
        """
        if self.df is None or not self.score_columns:
            return {}
        
        # 计算每位学生的平均成绩
        avg_scores = self.df[self.score_columns].mean(axis=1)
        
        # 统计低分学生
        low_score_mask = avg_scores < low_score_threshold
        low_score_count = low_score_mask.sum()
        total_count = len(avg_scores)
        low_score_ratio = (low_score_count / total_count * 100) if total_count > 0 else 0
        
        # 获取低分学生列表
        low_score_students = self.df[low_score_mask].copy()
        low_score_students['平均成绩'] = avg_scores[low_score_mask].round(2)
        
        # 整理结果列
        result_columns = []
        if self.student_id_col:
            result_columns.append(self.student_id_col)
        if self.student_name_col:
            result_columns.append(self.student_name_col)
        result_columns.append('平均成绩')
        
        return {
            'low_score_count': int(low_score_count),
            'total_count': int(total_count),
            'low_score_ratio': round(low_score_ratio, 2),
            'low_score_threshold': low_score_threshold,
            'low_score_students': low_score_students[result_columns] if result_columns else low_score_students
        }
    
    def calculate_above_score_ratio(self, target_score: float) -> Dict:
        """
        计算平均分超过指定分数的学生占比
        
        Args:
            target_score: 目标分数
            
        Returns:
            包含统计信息的字典
        """
        if self.df is None or not self.score_columns:
            return {}
        
        # 计算每位学生的平均成绩
        avg_scores = self.df[self.score_columns].mean(axis=1)
        
        # 统计超过目标分数的学生
        above_mask = avg_scores >= target_score
        above_count = above_mask.sum()
        total_count = len(avg_scores)
        above_ratio = (above_count / total_count * 100) if total_count > 0 else 0
        
        # 获取超过目标分数的学生列表
        above_students = self.df[above_mask].copy()
        above_students['平均成绩'] = avg_scores[above_mask].round(2)
        
        # 整理结果列
        result_columns = []
        if self.student_id_col:
            result_columns.append(self.student_id_col)
        if self.student_name_col:
            result_columns.append(self.student_name_col)
        result_columns.append('平均成绩')
        
        return {
            'above_count': int(above_count),
            'total_count': int(total_count),
            'above_ratio': round(above_ratio, 2),
            'target_score': target_score,
            'above_students': above_students[result_columns] if result_columns else above_students
        }
    
    def get_score_distribution(self) -> Dict:
        """
        获取成绩分布统计
        
        Returns:
            包含成绩分布的字典
        """
        if self.df is None or not self.score_columns:
            return {}
        
        avg_scores = self.df[self.score_columns].mean(axis=1)
        
        # 成绩分段
        bins = [0, 60, 70, 80, 90, 101]
        labels = ['不及格(0-59)', '及格(60-69)', '中等(70-79)', '良好(80-89)', '优秀(90-100)']
        
        # 计算分段统计
        score_categories = pd.cut(avg_scores, bins=bins, labels=labels, right=False)
        distribution = score_categories.value_counts().sort_index()
        
        # 计算百分比
        distribution_percent = (distribution / distribution.sum() * 100).round(2)
        
        return {
            'distribution': distribution.to_dict(),
            'distribution_percent': distribution_percent.to_dict(),
            'mean': round(avg_scores.mean(), 2),
            'median': round(avg_scores.median(), 2),
            'std': round(avg_scores.std(), 2),
            'min': round(avg_scores.min(), 2),
            'max': round(avg_scores.max(), 2)
        }
    
    def get_raw_data(self) -> pd.DataFrame:
        """
        获取原始数据
        
        Returns:
            原始DataFrame
        """
        return self.df.copy() if self.df is not None else pd.DataFrame()
