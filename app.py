import streamlit as st
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
from data_processor import ExcelDataProcessor
import tempfile
import os

# 页面配置
st.set_page_config(
    page_title="Excel学生成绩可视化工具",
    page_icon="📊",
    layout="wide",
    initial_sidebar_state="expanded"
)

# 自定义CSS样式
st.markdown("""
<style>
    .main-header {
        font-size: 2.5rem;
        color: #1f77b4;
        text-align: center;
        margin-bottom: 2rem;
        font-weight: bold;
    }
    .sub-header {
        font-size: 1.5rem;
        color: #2c3e50;
        margin-top: 2rem;
        margin-bottom: 1rem;
        font-weight: bold;
    }
    .metric-card {
        background-color: #f8f9fa;
        border-radius: 10px;
        padding: 1.5rem;
        margin: 0.5rem 0;
        box-shadow: 0 4px 6px rgba(0, 0, 0, 0.1);
        text-align: center;
    }
    .metric-value {
        font-size: 2rem;
        font-weight: bold;
        color: #1f77b4;
    }
    .metric-label {
        font-size: 1rem;
        color: #6c757d;
        margin-top: 0.5rem;
    }
    .warning-card {
        background-color: #fff3cd;
        border-left: 5px solid #ffc107;
        padding: 1rem;
        border-radius: 5px;
        margin: 1rem 0;
    }
    .success-card {
        background-color: #d4edda;
        border-left: 5px solid #28a745;
        padding: 1rem;
        border-radius: 5px;
        margin: 1rem 0;
    }
    .error-card {
        background-color: #f8d7da;
        border-left: 5px solid #dc3545;
        padding: 1rem;
        border-radius: 5px;
        margin: 1rem 0;
    }
</style>
""", unsafe_allow_html=True)

# 初始化数据处理器
if 'processor' not in st.session_state:
    st.session_state.processor = ExcelDataProcessor()
if 'columns_identified' not in st.session_state:
    st.session_state.columns_identified = False
if 'data_loaded' not in st.session_state:
    st.session_state.data_loaded = False


def main():
    # 主标题
    st.markdown('<h1 class="main-header">📊 Excel学生成绩可视化工具</h1>', unsafe_allow_html=True)
    
    # 侧边栏 - 文件上传和配置
    with st.sidebar:
        st.header("⚙️ 操作面板")
        
        # 文件上传
        st.subheader("📁 上传Excel文件")
        uploaded_file = st.file_uploader("请选择Excel文件 (.xlsx, .xls)", type=['xlsx', 'xls'])
        
        if uploaded_file is not None:
            # 保存到临时文件
            with tempfile.NamedTemporaryFile(delete=False, suffix='.xlsx') as tmp_file:
                tmp_file.write(uploaded_file.getvalue())
                tmp_path = tmp_file.name
            
            # 加载Excel文件
            success, message = st.session_state.processor.load_excel(tmp_path)
            
            if success:
                st.session_state.data_loaded = True
                st.success("✅ 文件加载成功！")
                
                # 自动识别列
                columns = st.session_state.processor.identify_columns()
                st.session_state.columns_identified = True
                
                # 列选择
                st.subheader("🔧 列选择配置")
                
                all_columns = list(st.session_state.processor.get_raw_data().columns)
                
                # 学号列选择
                student_id_col = st.selectbox(
                    "选择学号列（可选）",
                    options=['无'] + all_columns,
                    index=0 if not columns['id_columns'] else all_columns.index(columns['id_columns'][0]) + 1 if columns['id_columns'] else 0
                )
                
                # 姓名列选择
                student_name_col = st.selectbox(
                    "选择姓名列（可选）",
                    options=['无'] + all_columns,
                    index=0 if not columns['name_columns'] else all_columns.index(columns['name_columns'][0]) + 1 if columns['name_columns'] else 0
                )
                
                # 成绩列选择
                default_score_cols = columns['score_columns'] if columns['score_columns'] else []
                score_columns = st.multiselect(
                    "选择成绩列（可多选）",
                    options=all_columns,
                    default=default_score_cols
                )
                
                # 确认列选择
                if st.button("确认列选择"):
                    if not score_columns:
                        st.error("❌ 请至少选择一列成绩列！")
                    else:
                        # 设置列
                        sid_col = student_id_col if student_id_col != '无' else None
                        sname_col = student_name_col if student_name_col != '无' else None
                        st.session_state.processor.set_columns(sid_col, sname_col, score_columns)
                        st.success("✅ 列选择已确认！")
                
                # 清理临时文件
                os.unlink(tmp_path)
            else:
                st.error(f"❌ {message}")
        
        # 分隔线
        st.markdown("---")
        
        # 工具说明
        st.markdown("""
        ### 📖 使用说明
        1. 上传Excel格式的学生成绩文件
        2. 选择对应的列（学号、姓名、成绩列）
        3. 点击"确认列选择"
        4. 在主界面查看分析结果
        """)
        
        st.markdown("""
        ### ⚠️ 异常学生判定
        - 学生有 **3次及以上** 作业为0分
        - 将被标记为"异常学生"
        """)

    # 主内容区域
    if st.session_state.data_loaded and st.session_state.columns_identified:
        # 显示原始数据预览
        st.markdown('<h2 class="sub-header">📋 原始数据预览</h2>', unsafe_allow_html=True)
        with st.expander("点击查看原始数据"):
            raw_data = st.session_state.processor.get_raw_data()
            st.dataframe(raw_data, use_container_width=True)
            st.write(f"共 {len(raw_data)} 条记录，{len(raw_data.columns)} 列")
        
        # 计算并显示分析结果
        if st.session_state.processor.score_columns:
            # 1. 平均成绩分析
            st.markdown('<h2 class="sub-header">📊 平均成绩分析</h2>', unsafe_allow_html=True)
            
            avg_scores = st.session_state.processor.calculate_average_scores()
            
            # 显示平均成绩表格
            st.dataframe(avg_scores, use_container_width=True)
            
            # 显示平均成绩统计
            col1, col2, col3, col4 = st.columns(4)
            
            mean_score = avg_scores['平均成绩'].mean()
            median_score = avg_scores['平均成绩'].median()
            max_score = avg_scores['平均成绩'].max()
            min_score = avg_scores['平均成绩'].min()
            
            with col1:
                st.markdown(f"""
                <div class="metric-card">
                    <div class="metric-value">{mean_score:.2f}</div>
                    <div class="metric-label">班级平均分</div>
                </div>
                """, unsafe_allow_html=True)
            
            with col2:
                st.markdown(f"""
                <div class="metric-card">
                    <div class="metric-value">{median_score:.2f}</div>
                    <div class="metric-label">班级中位数</div>
                </div>
                """, unsafe_allow_html=True)
            
            with col3:
                st.markdown(f"""
                <div class="metric-card">
                    <div class="metric-value">{max_score:.2f}</div>
                    <div class="metric-label">最高分</div>
                </div>
                """, unsafe_allow_html=True)
            
            with col4:
                st.markdown(f"""
                <div class="metric-card">
                    <div class="metric-value">{min_score:.2f}</div>
                    <div class="metric-label">最低分</div>
                </div>
                """, unsafe_allow_html=True)
            
            # 平均成绩分布图
            st.subheader("平均成绩分布图")
            
            fig_hist = px.histogram(
                avg_scores, 
                x='平均成绩', 
                nbins=20,
                title='平均成绩分布直方图',
                labels={'平均成绩': '分数', 'count': '人数'},
                color_discrete_sequence=['#1f77b4']
            )
            fig_hist.update_layout(bargap=0.1)
            st.plotly_chart(fig_hist, use_container_width=True)
            
            # 箱线图
            fig_box = px.box(
                avg_scores, 
                y='平均成绩',
                title='平均成绩箱线图',
                labels={'平均成绩': '分数'},
                color_discrete_sequence=['#2ca02c']
            )
            st.plotly_chart(fig_box, use_container_width=True)
            
            # 2. 异常学生分析
            st.markdown('<h2 class="sub-header">⚠️ 异常学生分析</h2>', unsafe_allow_html=True)
            
            # 允许调整0分阈值
            zero_threshold = st.slider("0分次数阈值", min_value=1, max_value=10, value=3, step=1)
            
            abnormal_count, abnormal_students = st.session_state.processor.detect_abnormal_students(
                zero_threshold=zero_threshold
            )
            
            # 显示异常学生统计
            col1, col2 = st.columns(2)
            
            with col1:
                st.markdown(f"""
                <div class="metric-card">
                    <div class="metric-value" style="color: {'#dc3545' if abnormal_count > 0 else '#28a745'}">{abnormal_count}</div>
                    <div class="metric-label">异常学生数量</div>
                </div>
                """, unsafe_allow_html=True)
            
            with col2:
                total_students = len(avg_scores)
                abnormal_ratio = (abnormal_count / total_students * 100) if total_students > 0 else 0
                st.markdown(f"""
                <div class="metric-card">
                    <div class="metric-value" style="color: {'#dc3545' if abnormal_ratio > 0 else '#28a745'}">{abnormal_ratio:.2f}%</div>
                    <div class="metric-label">异常学生占比</div>
                </div>
                """, unsafe_allow_html=True)
            
            # 显示异常学生名单
            if abnormal_count > 0:
                st.markdown('<div class="warning-card">⚠️ 以下学生被标记为异常学生（3次及以上0分）</div>', unsafe_allow_html=True)
                st.dataframe(abnormal_students, use_container_width=True)
            else:
                st.markdown('<div class="success-card">✅ 没有发现异常学生</div>', unsafe_allow_html=True)
            
            # 3. 低分学生分析
            st.markdown('<h2 class="sub-header">📉 低分学生分析</h2>', unsafe_allow_html=True)
            
            # 允许调整低分阈值
            low_score_threshold = st.slider("低分阈值（分）", min_value=0, max_value=100, value=60, step=5)
            
            low_score_stats = st.session_state.processor.calculate_low_score_ratio(
                low_score_threshold=low_score_threshold
            )
            
            if low_score_stats:
                # 显示低分统计
                col1, col2, col3 = st.columns(3)
                
                with col1:
                    st.markdown(f"""
                    <div class="metric-card">
                        <div class="metric-value">{low_score_stats['low_score_count']}</div>
                        <div class="metric-label">低分学生数量</div>
                    </div>
                    """, unsafe_allow_html=True)
                
                with col2:
                    st.markdown(f"""
                    <div class="metric-card">
                        <div class="metric-value">{low_score_stats['total_count']}</div>
                        <div class="metric-label">总学生数量</div>
                    </div>
                    """, unsafe_allow_html=True)
                
                with col3:
                    color = '#dc3545' if low_score_stats['low_score_ratio'] > 30 else '#ffc107' if low_score_stats['low_score_ratio'] > 10 else '#28a745'
                    st.markdown(f"""
                    <div class="metric-card">
                        <div class="metric-value" style="color: {color}">{low_score_stats['low_score_ratio']}%</div>
                        <div class="metric-label">低分学生占比</div>
                    </div>
                    """, unsafe_allow_html=True)
                
                # 显示低分学生名单
                if low_score_stats['low_score_count'] > 0:
                    with st.expander("查看低分学生名单"):
                        st.dataframe(low_score_stats['low_score_students'], use_container_width=True)
            
            # 4. 成绩分布统计
            st.markdown('<h2 class="sub-header">📈 成绩分布统计</h2>', unsafe_allow_html=True)
            
            distribution = st.session_state.processor.get_score_distribution()
            
            if distribution:
                # 饼图显示成绩分布
                labels = list(distribution['distribution'].keys())
                values = list(distribution['distribution'].values())
                
                fig_pie = px.pie(
                    names=labels,
                    values=values,
                    title='成绩等级分布',
                    color_discrete_sequence=px.colors.qualitative.Set3
                )
                st.plotly_chart(fig_pie, use_container_width=True)
                
                # 详细统计数据
                st.subheader("详细统计数据")
                col1, col2, col3, col4, col5 = st.columns(5)
                
                with col1:
                    st.metric("平均分", f"{distribution['mean']:.2f}")
                with col2:
                    st.metric("中位数", f"{distribution['median']:.2f}")
                with col3:
                    st.metric("标准差", f"{distribution['std']:.2f}")
                with col4:
                    st.metric("最低分", f"{distribution['min']:.2f}")
                with col5:
                    st.metric("最高分", f"{distribution['max']:.2f}")
                
                # 成绩分段统计
                st.subheader("成绩分段统计")
                dist_df = pd.DataFrame({
                    '等级': labels,
                    '人数': values,
                    '占比(%)': [f"{p:.2f}" for p in distribution['distribution_percent'].values()]
                })
                st.dataframe(dist_df, use_container_width=True)
            
            # 5. 自定义分数查询
            st.markdown('<h2 class="sub-header">🎯 自定义分数查询</h2>', unsafe_allow_html=True)
            
            st.markdown("""
            <div style="background-color: #e9ecef; padding: 1rem; border-radius: 5px; margin-bottom: 1rem;">
                输入一个目标分数，查询平均分<strong>超过或等于</strong>该分数的学生占比。
            </div>
            """, unsafe_allow_html=True)
            
            # 输入目标分数
            target_score = st.number_input(
                "请输入目标分数",
                min_value=0.0,
                max_value=100.0,
                value=80.0,
                step=0.5
            )
            
            if st.button("查询"):
                above_stats = st.session_state.processor.calculate_above_score_ratio(target_score)
                
                if above_stats:
                    # 显示查询结果
                    col1, col2, col3 = st.columns(3)
                    
                    with col1:
                        st.markdown(f"""
                        <div class="metric-card">
                            <div class="metric-value">{above_stats['above_count']}</div>
                            <div class="metric-label">超过 {target_score} 分的学生数</div>
                        </div>
                        """, unsafe_allow_html=True)
                    
                    with col2:
                        st.markdown(f"""
                        <div class="metric-card">
                            <div class="metric-value">{above_stats['total_count']}</div>
                            <div class="metric-label">总学生数量</div>
                        </div>
                        """, unsafe_allow_html=True)
                    
                    with col3:
                        color = '#28a745' if above_stats['above_ratio'] > 50 else '#ffc107' if above_stats['above_ratio'] > 20 else '#dc3545'
                        st.markdown(f"""
                        <div class="metric-card">
                            <div class="metric-value" style="color: {color}">{above_stats['above_ratio']}%</div>
                            <div class="metric-label">超过 {target_score} 分的学生占比</div>
                        </div>
                        """, unsafe_allow_html=True)
                    
                    # 显示学生名单
                    if above_stats['above_count'] > 0:
                        with st.expander(f"查看平均分≥{target_score}分的学生名单"):
                            st.dataframe(above_stats['above_students'], use_container_width=True)
    else:
        # 欢迎界面
        st.markdown("""
        <div style="text-align: center; padding: 3rem 0;">
            <h2 style="color: #495057; margin-bottom: 2rem;">👋 欢迎使用Excel学生成绩可视化工具</h2>
            <p style="font-size: 1.2rem; color: #6c757d; margin-bottom: 2rem;">
                请在左侧面板上传您的Excel成绩文件开始分析
            </p>
            
            <div style="display: flex; justify-content: center; gap: 2rem; flex-wrap: wrap; margin-top: 3rem;">
                <div style="background-color: #f8f9fa; padding: 2rem; border-radius: 10px; width: 250px; box-shadow: 0 4px 6px rgba(0,0,0,0.1);">
                    <h3 style="color: #1f77b4; margin-bottom: 1rem;">📊 平均成绩</h3>
                    <p style="color: #6c757d;">自动计算每位学生的平均成绩，提供班级整体统计</p>
                </div>
                
                <div style="background-color: #f8f9fa; padding: 2rem; border-radius: 10px; width: 250px; box-shadow: 0 4px 6px rgba(0,0,0,0.1);">
                    <h3 style="color: #dc3545; margin-bottom: 1rem;">⚠️ 异常检测</h3>
                    <p style="color: #6c757d;">自动检测3次及以上0分的异常学生，提供详细名单</p>
                </div>
                
                <div style="background-color: #f8f9fa; padding: 2rem; border-radius: 10px; width: 250px; box-shadow: 0 4px 6px rgba(0,0,0,0.1);">
                    <h3 style="color: #ffc107; margin-bottom: 1rem;">📉 低分分析</h3>
                    <p style="color: #6c757d;">统计低于指定分数的学生占比，支持自定义阈值</p>
                </div>
                
                <div style="background-color: #f8f9fa; padding: 2rem; border-radius: 10px; width: 250px; box-shadow: 0 4px 6px rgba(0,0,0,0.1);">
                    <h3 style="color: #28a745; margin-bottom: 1rem;">🎯 自定义查询</h3>
                    <p style="color: #6c757d;">输入目标分数，查询超过该分数的学生占比和名单</p>
                </div>
            </div>
        </div>
        """, unsafe_allow_html=True)


if __name__ == "__main__":
    main()
