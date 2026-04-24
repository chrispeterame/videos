import pandas as pd
import numpy as np
import random

# 设置随机种子
np.random.seed(42)
random.seed(42)

# 生成学生数据
num_students = 50
num_assignments = 8

# 学生信息
students = []
for i in range(num_students):
    student = {
        '学号': f'S{2024001 + i:06d}',
        '姓名': f'学生{i+1:02d}'
    }
    students.append(student)

# 转换为DataFrame
df = pd.DataFrame(students)

# 生成作业成绩
for i in range(num_assignments):
    # 正常成绩：正态分布，均值85，标准差10
    normal_scores = np.random.normal(85, 10, num_students)
    # 限制在0-100之间
    normal_scores = np.clip(normal_scores, 0, 100)
    
    # 随机选择一些学生设置为0分（模拟异常学生）
    # 确保有几个学生有多次0分
    if i < 4:
        # 前4次作业，设置一些0分
        zero_indices = random.sample(range(num_students), 8)
        for idx in zero_indices:
            normal_scores[idx] = 0
    
    # 添加到DataFrame
    df[f'作业{i+1}'] = normal_scores.round(1)

# 确保有几个学生有3次及以上0分
# 学生3, 7, 12, 18 设置为有3次以上0分
abnormal_students = [2, 6, 11, 17, 25]  # 索引从0开始
for student_idx in abnormal_students:
    # 随机选择3-5次作业设置为0分
    num_zeros = random.randint(3, 5)
    assignment_indices = random.sample(range(num_assignments), num_zeros)
    for assign_idx in assignment_indices:
        df.loc[student_idx, f'作业{assign_idx+1}'] = 0

# 保存为Excel文件
df.to_excel('sample_student_scores.xlsx', index=False, engine='openpyxl')

print("示例数据文件已生成: sample_student_scores.xlsx")
print(f"学生数量: {len(df)}")
print(f"作业数量: {num_assignments}")
print("\n数据预览:")
print(df.head())

# 检查0分次数
zero_counts = (df[[f'作业{i+1}' for i in range(num_assignments)]] == 0).sum(axis=1)
print("\n各学生0分次数统计:")
print(zero_counts.value_counts().sort_index())
print("\n有3次及以上0分的学生:")
abnormal = df[zero_counts >= 3]
print(f"数量: {len(abnormal)}")
print(abnormal[['学号', '姓名']])
