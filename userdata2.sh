#!/bin/bash
apt update
apt install -y apache2

# Get Instance Id using instance metadata
INSTANCE_ID=$(curl -s http://169.254.169.254/latest/meta-data/instance-id)

# Install AWS CLI
apt install -y awscli

# Download images from S3 bucket and save to /var/www/html
# aws s3 cp s3://my_test_bucket_shaka_g/ /var/www/html/ --recursive

# Create a simple HTML file to display on the web server and display the images

cat <<EOF > /var/www/html/index.html
<!DOCTYPE html>
<html>
<head>
    <title>Welcome to My Web Server</title>
    # Add animation and additional styling to the page using @keyframes
    <style>
        body {
            font-family: Arial, sans-serif;
            text-align: center;
            background-color: #f0f0f0;
        }
        h1 {
            color: #333;
            margin-top: 50px;
        }
        .images {
            display: flex;
            justify-content: center;
            flex-wrap: wrap;
            margin-top: 30px;
        }
        .images img {
            width: 200px;
            height: 200px;
            margin: 10px;
            border-radius: 10px;
            transition: transform 0.3s ease-in-out;
        }
        .images img:hover {
            transform: scale(1.1);
        }
         @keyframes fadeIn {
            from { opacity: 0; }
            to { opacity: 1; }
        }
        .images img {
            animation: fadeIn 2s ease-in-out;
        }
    </style>
</head>
<body>
    <h1>This is my Shaka Terraform project</h1>
    <h2>Instance ID: $INSTANCE_ID</h2>
    <div class="images">
        <img src="https://picsum.photos/id/1015/200/200" alt="Image 1">
        <img src="https://picsum.photos/id/1025/200/200" alt="Image 2">
        <img src="https://picsum.photos/id/1035/200/200" alt="Image 3">
    </div>
</body>
</html>
EOF
  
systemctl start apache2
systemctl enable apache2