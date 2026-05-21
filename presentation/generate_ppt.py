import os
import sys

def check_and_install_dependencies():
    try:
        import pptx
    except ImportError:
        print("[*] 'python-pptx' library is not installed. Attempting to install it now...")
        import subprocess
        try:
            subprocess.check_call([sys.executable, "-m", "pip", "install", "python-pptx"])
            print("[+] Successfully installed 'python-pptx'!")
        except Exception as e:
            print(f"[-] Automated installation failed: {e}")
            print("[-] Please run 'pip install python-pptx' manually first, then execute this script.")
            sys.exit(1)

# Check dependencies
check_and_install_dependencies()

from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN

def create_presentation():
    prs = Presentation()
    
    # Set to 16:9 widescreen layout
    prs.slide_width = Inches(13.333)
    prs.slide_height = Inches(7.5)
    
    # Theme colors
    BG_DARK = RGBColor(10, 10, 26)       # #0a0a1a (Dark Navy)
    CARD_BG = RGBColor(26, 26, 46)       # #1a1a2e (Slightly lighter navy)
    TEXT_LIGHT = RGBColor(240, 240, 240) # White/light gray
    TEXT_MUTED = RGBColor(160, 160, 176) # Light slate gray
    
    CYAN = RGBColor(0, 212, 255)         # Accent Cyan
    GREEN = RGBColor(0, 255, 136)        # Accent Green
    PURPLE = RGBColor(139, 92, 246)      # Accent Purple
    ORANGE = RGBColor(255, 107, 53)      # Accent Orange

    # Helper function to apply dark background
    def set_dark_background(slide):
        background = slide.background
        fill = background.fill
        fill.solid()
        fill.fore_color.rgb = BG_DARK

    # Helper function to add a standard slide title
    def add_slide_title(slide, text):
        title_box = slide.shapes.add_textbox(Inches(0.8), Inches(0.5), Inches(11.7), Inches(0.8))
        tf = title_box.text_frame
        tf.word_wrap = True
        p = tf.paragraphs[0]
        p.text = text
        p.font.name = 'Arial Black'
        p.font.size = Pt(36)
        p.font.bold = True
        p.font.color.rgb = CYAN
        return title_box

    # Layouts
    blank_layout = prs.slide_layouts[6] # Blank slide layout

    # ==========================================
    # SLIDE 1: TITLE SLIDE
    # ==========================================
    slide_1 = prs.slides.add_slide(blank_layout)
    set_dark_background(slide_1)
    
    # Title Text Frame
    tb = slide_1.shapes.add_textbox(Inches(1.0), Inches(2.2), Inches(11.3), Inches(3.0))
    tf = tb.text_frame
    tf.word_wrap = True
    
    p = tf.paragraphs[0]
    p.text = "LeatherCAD"
    p.font.name = 'Arial Black'
    p.font.size = Pt(64)
    p.font.bold = True
    p.font.color.rgb = CYAN
    p.alignment = PP_ALIGN.CENTER
    
    p2 = tf.add_paragraph()
    p2.text = "DevOps & Cloud Infrastructure"
    p2.font.name = 'Arial'
    p2.font.size = Pt(28)
    p2.font.bold = True
    p2.font.color.rgb = PURPLE
    p2.alignment = PP_ALIGN.CENTER
    p2.space_before = Pt(10)
    
    p3 = tf.add_paragraph()
    p3.text = "Enterprise-Grade CI/CD, Containerization & Observability"
    p3.font.name = 'Arial'
    p3.font.size = Pt(18)
    p3.font.color.rgb = TEXT_MUTED
    p3.alignment = PP_ALIGN.CENTER
    p3.space_before = Pt(10)

    p4 = tf.add_paragraph()
    p4.text = "Presented by LeatherCAD DevOps Team | May 2026"
    p4.font.name = 'Arial'
    p4.font.size = Pt(14)
    p4.font.color.rgb = GREEN
    p4.alignment = PP_ALIGN.CENTER
    p4.space_before = Pt(40)

    # ==========================================
    # SLIDE 2: PROJECT OVERVIEW
    # ==========================================
    slide_2 = prs.slides.add_slide(blank_layout)
    set_dark_background(slide_2)
    add_slide_title(slide_2, "Project Overview")
    
    # Subtitle
    tb = slide_2.shapes.add_textbox(Inches(0.8), Inches(1.2), Inches(11.7), Inches(0.4))
    tb.text_frame.text = "MERN Stack E-Commerce Platform for Custom Leather Products"
    tb.text_frame.paragraphs[0].font.name = 'Arial'
    tb.text_frame.paragraphs[0].font.size = Pt(16)
    tb.text_frame.paragraphs[0].font.color.rgb = TEXT_MUTED
    
    # Left Column (Core Features)
    tb_left = slide_2.shapes.add_textbox(Inches(0.8), Inches(2.0), Inches(5.6), Inches(4.5))
    tf_left = tb_left.text_frame
    tf_left.word_wrap = True
    
    p = tf_left.paragraphs[0]
    p.text = "Core Features & Architecture:"
    p.font.name = 'Arial Black'
    p.font.size = Pt(20)
    p.font.color.rgb = PURPLE
    p.space_after = Pt(14)
    
    bullets = [
        "3D Product Customizer: Interactive Three.js product preview (textures, coloring, engraving).",
        "AI Assistant: Gemini AI integrations for design suggestions and style choices.",
        "Management: Full Admin panel, order tracking system, role-based access controls.",
        "User Auth: Secured using Clerk Authentication middleware (Admin, Seller, Customer roles)."
    ]
    for b in bullets:
        p_b = tf_left.add_paragraph()
        p_b.text = "• " + b
        p_b.font.name = 'Arial'
        p_b.font.size = Pt(14)
        p_b.font.color.rgb = TEXT_LIGHT
        p_b.space_after = Pt(10)
        
    # Right Column (Tech Stack)
    tb_right = slide_2.shapes.add_textbox(Inches(6.8), Inches(2.0), Inches(5.7), Inches(4.5))
    tf_right = tb_right.text_frame
    tf_right.word_wrap = True
    
    p = tf_right.paragraphs[0]
    p.text = "Technology Stack:"
    p.font.name = 'Arial Black'
    p.font.size = Pt(20)
    p.font.color.rgb = GREEN
    p.space_after = Pt(14)
    
    stack = [
        "Frontend Framework: React 18, Vite, Tailwind CSS",
        "Backend Framework: Node.js, Express.js",
        "Database Layer: MongoDB Atlas (Managed Cloud)",
        "Libraries: Three.js, Clerk API, Axios, prom-client",
        "Hosting: Containerized deploy on AWS (EKS / ECS)"
    ]
    for s in stack:
        p_s = tf_right.add_paragraph()
        p_s.text = "➔ " + s
        p_s.font.name = 'Arial'
        p_s.font.size = Pt(14)
        p_s.font.color.rgb = TEXT_LIGHT
        p_s.space_after = Pt(10)

    # ==========================================
    # SLIDE 3: SYSTEM ARCHITECTURE
    # ==========================================
    slide_3 = prs.slides.add_slide(blank_layout)
    set_dark_background(slide_3)
    add_slide_title(slide_3, "System Architecture")
    
    tb = slide_3.shapes.add_textbox(Inches(0.8), Inches(1.5), Inches(11.7), Inches(5.0))
    tf = tb.text_frame
    tf.word_wrap = True
    
    p = tf.paragraphs[0]
    p.text = "Cloud Topology & Data Flow Routing:"
    p.font.bold = True
    p.font.size = Pt(20)
    p.font.color.rgb = PURPLE
    p.space_after = Pt(14)
    
    points = [
        "Client Browser: Interacts with static React assets served by Nginx on port 80.",
        "Ingress Routing: AWS Application Load Balancer (ALB) routes / to Frontend, /api to Backend.",
        "API Gateway: Express API handles database connections, state logic, and Prometheus metrics scraping.",
        "Cloud Storage ECR: AWS Container Registry holds audited Frontend and Backend images.",
        "Database Host: MongoDB Atlas handles transactional state over TLS/TCP port 27017."
    ]
    for pt in points:
        p_b = tf.add_paragraph()
        p_b.text = "• " + pt
        p_b.font.size = Pt(15)
        p_b.font.color.rgb = TEXT_LIGHT
        p_b.space_after = Pt(12)

    # ==========================================
    # SLIDE 4: DOCKER CONTAINERIZATION
    # ==========================================
    slide_4 = prs.slides.add_slide(blank_layout)
    set_dark_background(slide_4)
    add_slide_title(slide_4, "Containerization with Docker")
    
    # Left Column (Frontend)
    tb_left = slide_4.shapes.add_textbox(Inches(0.8), Inches(1.8), Inches(5.6), Inches(4.8))
    tf_left = tb_left.text_frame
    tf_left.word_wrap = True
    p = tf_left.paragraphs[0]
    p.text = "Frontend: Multi-stage Build"
    p.font.name = 'Arial Black'
    p.font.size = Pt(20)
    p.font.color.rgb = CYAN
    p.space_after = Pt(10)
    
    fe_points = [
        "Stage 1 (Build): Uses 'node:18-alpine' to install dependencies and run 'npm run build'.",
        "Stage 2 (Serve): Copies compiled /dist directory assets into a clean 'nginx:alpine' serving path.",
        "Exposes port 80 with optimized Gzip compression configuration.",
        "Minimal Footprint: Drastically reduces final container image size by stripping source files (reduced to ~22MB)."
    ]
    for fe in fe_points:
        p_b = tf_left.add_paragraph()
        p_b.text = "• " + fe
        p_b.font.size = Pt(14)
        p_b.font.color.rgb = TEXT_LIGHT
        p_b.space_after = Pt(10)
        
    # Right Column (Backend)
    tb_right = slide_4.shapes.add_textbox(Inches(6.8), Inches(1.8), Inches(5.7), Inches(4.8))
    tf_right = tb_right.text_frame
    tf_right.word_wrap = True
    p = tf_right.paragraphs[0]
    p.text = "Backend: Production Image"
    p.font.name = 'Arial Black'
    p.font.size = Pt(20)
    p.font.color.rgb = ORANGE
    p.space_after = Pt(10)
    
    be_points = [
        "Base environment built on lightweight, secure 'node:18-alpine'.",
        "Excludes devDependencies using 'npm ci --only=production' to prevent package bloat.",
        "Liveness Probes: Installs 'wget' or 'curl' for localized HTTP health-checks inside the pod.",
        "Auto-restart parameters hook directly into Docker Compose or Kubernetes controllers."
    ]
    for be in be_points:
        p_b = tf_right.add_paragraph()
        p_b.text = "• " + be
        p_b.font.size = Pt(14)
        p_b.font.color.rgb = TEXT_LIGHT
        p_b.space_after = Pt(10)

    # ==========================================
    # SLIDE 5: CI/CD PIPELINE
    # ==========================================
    slide_5 = prs.slides.add_slide(blank_layout)
    set_dark_background(slide_5)
    add_slide_title(slide_5, "Automated CI/CD Pipeline (Jenkins)")
    
    tb = slide_5.shapes.add_textbox(Inches(0.8), Inches(1.8), Inches(11.7), Inches(5.0))
    tf = tb.text_frame
    tf.word_wrap = True
    
    p = tf.paragraphs[0]
    p.text = "Pipeline Orchestration Flow (5 Core Stages):"
    p.font.bold = True
    p.font.size = Pt(20)
    p.font.color.rgb = PURPLE
    p.space_after = Pt(14)
    
    stages = [
        "Stage 1: Checkout Code — Polled automatically via GitHub webhook integration upon repository pushes.",
        "Stage 2: Code Verification — Runs fast validation and dependency testing ('npm ci' and 'npm run lint').",
        "Stage 3: Image Compilation — Simultaneously triggers parallel builds for client and server Docker containers.",
        "Stage 4: Registry Upload — Authenticates with AWS ECR and pushes tagged containers (uses Git commit short hash and :latest tags).",
        "Stage 5: Cluster Rollout — Executes 'kubectl rollout restart' to apply rolling updates across EKS nodes with zero downtime."
    ]
    for st in stages:
        p_b = tf.add_paragraph()
        p_b.text = st
        p_b.font.size = Pt(14)
        p_b.font.color.rgb = TEXT_LIGHT
        p_b.space_after = Pt(12)

    # ==========================================
    # SLIDE 6: TERRAFORM
    # ==========================================
    slide_6 = prs.slides.add_slide(blank_layout)
    set_dark_background(slide_6)
    add_slide_title(slide_6, "Infrastructure as Code (Terraform)")
    
    tb = slide_6.shapes.add_textbox(Inches(0.8), Inches(1.8), Inches(11.7), Inches(5.0))
    tf = tb.text_frame
    tf.word_wrap = True
    
    p = tf.paragraphs[0]
    p.text = "AWS Resource Provisioning Summary:"
    p.font.bold = True
    p.font.size = Pt(20)
    p.font.color.rgb = GREEN
    p.space_after = Pt(14)
    
    tf_points = [
        "Networking: Provisions custom VPC (10.0.0.0/16), Internet Gateway, and Route tables.",
        "Subnets: Segregates architecture into 2 Public (NAT Gateway hosts) and 2 Private (worker node hosts) Subnets.",
        "Registry Services: Creates ECR repositories for both frontend and backend modules with lifecycle policies.",
        "Kubernetes Compute: Provisions EKS Control Plane, managed Node Groups (t3.medium instances), and auto-scaling rules.",
        "Security Layers: Custom IAM Roles and Policies provisioned for cluster-node interfaces using least-privilege principles."
    ]
    for tfp in tf_points:
        p_b = tf.add_paragraph()
        p_b.text = "• " + tfp
        p_b.font.size = Pt(14)
        p_b.font.color.rgb = TEXT_LIGHT
        p_b.space_after = Pt(12)

    # ==========================================
    # SLIDE 7: KUBERNETES ORCHESTRATION
    # ==========================================
    slide_7 = prs.slides.add_slide(blank_layout)
    set_dark_background(slide_7)
    add_slide_title(slide_7, "Kubernetes Orchestration")
    
    # Left Column (Deploy Details)
    tb_left = slide_7.shapes.add_textbox(Inches(0.8), Inches(1.8), Inches(5.6), Inches(4.8))
    tf_left = tb_left.text_frame
    tf_left.word_wrap = True
    p = tf_left.paragraphs[0]
    p.text = "Deployment & Pod Orchestration:"
    p.font.name = 'Arial Black'
    p.font.size = Pt(20)
    p.font.color.rgb = CYAN
    p.space_after = Pt(10)
    
    k8s_points = [
        "Namespace Segmentation: Isolates active resources within the 'leathercad' namespace.",
        "Rolling Update Strategy: Deploys updates sequentially with maxSurge=1 and maxUnavailable=0 for zero downtime.",
        "Ingress Routing: Nginx Ingress routes traffic cleanly (path '/' to frontend, '/api' to backend).",
        "Load Balancing: Exposes ClusterIP and LoadBalancer services for interior and external networking."
    ]
    for kp in k8s_points:
        p_b = tf_left.add_paragraph()
        p_b.text = "• " + kp
        p_b.font.size = Pt(13)
        p_b.font.color.rgb = TEXT_LIGHT
        p_b.space_after = Pt(8)
        
    # Right Column (Resource Limits Table)
    tb_right = slide_7.shapes.add_textbox(Inches(6.8), Inches(1.8), Inches(5.7), Inches(4.8))
    tf_right = tb_right.text_frame
    tf_right.word_wrap = True
    p = tf_right.paragraphs[0]
    p.text = "Resource Allocations:"
    p.font.name = 'Arial Black'
    p.font.size = Pt(20)
    p.font.color.rgb = PURPLE
    p.space_after = Pt(10)
    
    limits = [
        "Backend CPU Request/Limit: 100m / 300m",
        "Backend Memory Request/Limit: 128Mi / 256Mi",
        "Frontend CPU Request/Limit: 50m / 200m",
        "Frontend Memory Request/Limit: 64Mi / 128Mi",
        "Min Replicas (HPA): 2 for both Front/Back",
        "Max Replicas (HPA): 6 for Frontend, 10 for Backend"
    ]
    for lim in limits:
        p_b = tf_right.add_paragraph()
        p_b.text = "➔ " + lim
        p_b.font.size = Pt(13)
        p_b.font.color.rgb = TEXT_LIGHT
        p_b.space_after = Pt(8)

    # ==========================================
    # SLIDE 8: NETWORKING & SECURITY
    # ==========================================
    slide_8 = prs.slides.add_slide(blank_layout)
    set_dark_background(slide_8)
    add_slide_title(slide_8, "Networking & Security Layers")
    
    tb = slide_8.shapes.add_textbox(Inches(0.8), Inches(1.8), Inches(11.7), Inches(5.0))
    tf = tb.text_frame
    tf.word_wrap = True
    
    p = tf.paragraphs[0]
    p.text = "Multi-Layered Security & Subnet Isolations:"
    p.font.bold = True
    p.font.size = Pt(20)
    p.font.color.rgb = ORANGE
    p.space_after = Pt(14)
    
    sec_points = [
        "Isolation: EKS nodes sit in private subnets, completely hidden from public ingress paths.",
        "Nat Translation: NAT Gateways routing egress commands so pods update without needing public IPs.",
        "ALB ACM Certificates: SSL/TLS handshakes terminated at the ALB controller using AWS Certificate Manager.",
        "Secret Management: Key secrets (MongoDB URL, auth tokens) are base64-encoded and mounted as Kubernetes Secrets.",
        "Express Shields: API incorporates 'cors' rules and HTTP header protections (Helmet.js)."
    ]
    for sp in sec_points:
        p_b = tf.add_paragraph()
        p_b.text = "• " + sp
        p_b.font.size = Pt(14)
        p_b.font.color.rgb = TEXT_LIGHT
        p_b.space_after = Pt(12)

    # ==========================================
    # SLIDE 9: AUTO-SCALING & HIGH AVAILABILITY
    # ==========================================
    slide_9 = prs.slides.add_slide(blank_layout)
    set_dark_background(slide_9)
    add_slide_title(slide_9, "Auto-Scaling & Resiliency")
    
    tb = slide_9.shapes.add_textbox(Inches(0.8), Inches(1.8), Inches(11.7), Inches(5.0))
    tf = tb.text_frame
    tf.word_wrap = True
    
    p = tf.paragraphs[0]
    p.text = "Dynamic Resource Provisioning Under Load:"
    p.font.bold = True
    p.font.size = Pt(20)
    p.font.color.rgb = GREEN
    p.space_after = Pt(14)
    
    scale_points = [
        "Horizontal Pod Autoscalers (HPAs): Monitors backend CPU utilization and triggers expansion when usage >70%.",
        "EKS Cluster Autoscaling: Dynamic node group limits scaling from 1 minimum node to 4 maximum nodes based on resource demand.",
        "Multi-AZ Availability: Clusters span across two availability zones (ap-south-1a and ap-south-1b) to handle zone failures.",
        "Self-Healing: Kubernetes automatically executes node health probes and replaces faulty or unresponsive containers.",
        "Outbound Routing: Traffic flows safely through elastic NAT Gateways configured for high-availability."
    ]
    for sc in scale_points:
        p_b = tf.add_paragraph()
        p_b.text = "• " + sc
        p_b.font.size = Pt(14)
        p_b.font.color.rgb = TEXT_LIGHT
        p_b.space_after = Pt(12)

    # ==========================================
    # SLIDE 10: MONITORING & OBSERVABILITY
    # ==========================================
    slide_10 = prs.slides.add_slide(blank_layout)
    set_dark_background(slide_10)
    add_slide_title(slide_10, "Observability & Alerting Stack")
    
    tb = slide_10.shapes.add_textbox(Inches(0.8), Inches(1.8), Inches(11.7), Inches(5.0))
    tf = tb.text_frame
    tf.word_wrap = True
    
    p = tf.paragraphs[0]
    p.text = "Observability Features (Prometheus + Grafana + AlertManager):"
    p.font.bold = True
    p.font.size = Pt(20)
    p.font.color.rgb = CYAN
    p.space_after = Pt(14)
    
    mon_points = [
        "Client Metrics: Express server runs 'prom-client' gathering active connections, latency (p95), and payload sizes.",
        "Prometheus Server: Scrapes backend '/metrics' route dynamically under Namespace: 'monitoring' every 30s.",
        "Grafana Panels: Renders premium dashboards tracking real-time HTTP rates, CPU load, and response metrics.",
        "AlertManager Configurations: Translates metrics thresholds into automated notification triggers.",
        "Pre-configured Alerts: HighErrorRate (>5% for 5m), HighLatency (>1s for 10m), and PodCrashLooping alert rules."
    ]
    for mp in mon_points:
        p_b = tf.add_paragraph()
        p_b.text = "• " + mp
        p_b.font.size = Pt(14)
        p_b.font.color.rgb = TEXT_LIGHT
        p_b.space_after = Pt(12)

    # ==========================================
    # SLIDE 11: DEPLOYMENT WORKFLOW
    # ==========================================
    slide_11 = prs.slides.add_slide(blank_layout)
    set_dark_background(slide_11)
    add_slide_title(slide_11, "Orchestration & Automation Scripts")
    
    tb = slide_11.shapes.add_textbox(Inches(0.8), Inches(1.8), Inches(11.7), Inches(5.0))
    tf = tb.text_frame
    tf.word_wrap = True
    
    p = tf.paragraphs[0]
    p.text = "Created DevOps Automation Scripts (in scripts/ folder):"
    p.font.bold = True
    p.font.size = Pt(20)
    p.font.color.rgb = PURPLE
    p.space_after = Pt(14)
    
    scripts = [
        "deploy-infra.sh: Initializes Terraform configurations, plans layout, and builds all primary AWS infrastructure resources.",
        "build-and-push.sh: Authenticates Docker client with ECR, compiles container environments, and pushes built tags.",
        "deploy-k8s.sh: Deploys application layers (Secrets, Deployments, services, HPA, and Ingress routing rules) sequentially.",
        "setup-monitoring.sh: Configures the monitoring namespace and runs the entire Prometheus, Grafana, and AlertManager stack."
    ]
    for scr in scripts:
        p_b = tf.add_paragraph()
        p_b.text = "• " + scr
        p_b.font.size = Pt(14)
        p_b.font.color.rgb = TEXT_LIGHT
        p_b.space_after = Pt(12)

    # ==========================================
    # SLIDE 12: SUMMARY & FUTURE ROADMAP
    # ==========================================
    slide_12 = prs.slides.add_slide(blank_layout)
    set_dark_background(slide_12)
    add_slide_title(slide_12, "Summary & Future Roadmap")
    
    # Left Column (Completed achievements)
    tb_left = slide_12.shapes.add_textbox(Inches(0.8), Inches(1.8), Inches(5.6), Inches(4.8))
    tf_left = tb_left.text_frame
    tf_left.word_wrap = True
    p = tf_left.paragraphs[0]
    p.text = "Completed Milestones:"
    p.font.name = 'Arial Black'
    p.font.size = Pt(20)
    p.font.color.rgb = GREEN
    p.space_after = Pt(10)
    
    milestones = [
        "Multi-stage Docker containers configured.",
        "CI/CD Jenkins automation configuration active.",
        "Terraform AWS infrastructure fully declared.",
        "Autoscaling Kubernetes deployments ready.",
        "Prometheus & Grafana monitoring online."
    ]
    for mi in milestones:
        p_b = tf_left.add_paragraph()
        p_b.text = "✓ " + mi
        p_b.font.size = Pt(14)
        p_b.font.color.rgb = TEXT_LIGHT
        p_b.space_after = Pt(10)
        
    # Right Column (Future goals)
    tb_right = slide_12.shapes.add_textbox(Inches(6.8), Inches(1.8), Inches(5.7), Inches(4.8))
    tf_right = tb_right.text_frame
    tf_right.word_wrap = True
    p = tf_right.paragraphs[0]
    p.text = "Future Roadmap:"
    p.font.name = 'Arial Black'
    p.font.size = Pt(20)
    p.font.color.rgb = CYAN
    p.space_after = Pt(10)
    
    roadmap = [
        "GitOps integration: Setting up ArgoCD declarative workflows.",
        "Service Mesh: Deploying Istio for strict mutual TLS.",
        "Centralized Logs: Implementing EFK (Elasticsearch + Kibana).",
        "Deployment options: Enabling automated canary rollouts."
    ]
    for rd in roadmap:
        p_b = tf_right.add_paragraph()
        p_b.text = "➔ " + rd
        p_b.font.size = Pt(14)
        p_b.font.color.rgb = TEXT_LIGHT
        p_b.space_after = Pt(10)

    # Save presentation
    output_path = os.path.join("c:\\Users\\OM\\Desktop\\LeatherCAD\\presentation", "leathercad_devops.pptx")
    prs.save(output_path)
    print(f"[+] PowerPoint presentation successfully created at: {output_path}")

if __name__ == "__main__":
    create_presentation()
