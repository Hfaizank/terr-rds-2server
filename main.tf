locals{
    
    instancetype= var.type
    }
    
    provider "aws" {
    region="us-east-1"
}

resource "aws_vpc" "myvpc" {
    cidr_block= "192.168.0.0/16"
    tags={
        Name= var.dome
    }

}

resource "aws_internet_gateway" "ig" {
    vpc_id= aws_vpc.myvpc.id
}
resource "aws_subnet" "pri-subnet" {  #subnet doesnt have a availabiity zone
    cidr_block= "192.168.1.0/24"
    vpc_id= aws_vpc.myvpc.id
    availability_zone="us-east-1a"
}

resource "aws_subnet" "pub-subnet-1" {  #subnet doesnt has availability zone
    cidr_block="192.168.2.0/24"
    vpc_id= aws_vpc.myvpc.id
      map_public_ip_on_launch = true  
    availability_zone= "us-east-1a"

}
resource "aws_subnet" "pub-subnet-2" {  #subnet doesnt has availability zone
    cidr_block="192.168.6.0/24"
    vpc_id= aws_vpc.myvpc.id
    availability_zone= "us-east-1b"
    map_public_ip_on_launch = true  #missed
}


resource "aws_subnet" "rds-subnet" {
    count=2
    cidr_block=["192.168.5.0/24","192.168.8.0/24"][count.index]
    vpc_id= aws_vpc.myvpc.id
    availability_zone=["us-east-1a", "us-east-1b"][count.index]

}

resource "aws_eip" "eip" {
    domain="vpc" #check this
    
}
resource "aws_nat_gateway" "nat-ig" {
    allocation_id= aws_eip.eip.id
    subnet_id= aws_subnet.pub-subnet-1.id
    depends_on=[aws_eip.eip , aws_internet_gateway.ig]  # check thisa its write it saying this two blocks get executed before this
}
resource "aws_route_table" "rt-pub" {
    vpc_id= aws_vpc.myvpc.id
    route {
        cidr_block= "0.0.0.0/0"
        gateway_id= aws_internet_gateway.ig.id   #check this  iots gateway_id not internet_gateway_id
    }
}
resource "aws_route_table" "rt-priv" {
    vpc_id= aws_vpc.myvpc.id
    route {
        cidr_block="0.0.0.0/0"                            #when cidr_blocks
        nat_gateway_id= aws_nat_gateway.nat-ig.id
    }
}

resource "aws_route_table" "rds-rt" {
    vpc_id=aws_vpc.myvpc.id
    route {
        cidr_block="0.0.0.0/0"                        #when to use "" and [] for cidr_block?
        nat_gateway_id= aws_nat_gateway.nat-ig.id
    }
}

resource "aws_route_table_association" "my-rt-pub-1" {
    subnet_id= aws_subnet.pub-subnet-1.id
    route_table_id= aws_route_table.rt-pub.id  #check this i think route_id
}

resource "aws_route_table_association" "my-rt-pub-2" {
    subnet_id= aws_subnet.pub-subnet-2.id
    route_table_id= aws_route_table.rt-pub.id  #check this i think route_id
}
resource "aws_route_table_association" "my-rt-pri" {
    subnet_id= aws_subnet.pri-subnet.id
    route_table_id= aws_route_table.rt-priv.id
}

resource "aws_route_table_association" "my-rt-rds" {
    count=2
    subnet_id= aws_subnet.rds-subnet[count.index].id
    route_table_id= aws_route_table.rds-rt.id        #when to use route_id?
}
resource "aws_security_group" "my-sg" {
    vpc_id= aws_vpc.myvpc.id             # does it requires the Name=?
    ingress {
        cidr_blocks=["0.0.0.0/0"]
        protocol= "tcp"
        to_port= 89   #here 80 not in ""
        from_port= 19
         }
    egress {
        cidr_blocks=["0.0.0.0/0"]
        protocol= "-1"
        to_port= 0
        from_port=0
    }
}
resource "aws_security_group" "sg-rds" {
    vpc_id= aws_vpc.myvpc.id
    ingress {
        security_groups= [aws_security_group.my-sg.id]
        protocol= "-1" 
        to_port= 0
        from_port=0 

    }
    egress {
        cidr_blocks= ["0.0.0.0/0"]
        protocol="-1"
        from_port= 0
        to_port= 0
    }
}
resource "aws_instance" "myec" {
 key_name= "ec2-kp-ashking"
 ami=var.ami
 instance_type= local.instancetype    #port opening for external traffic making ec2 ip public
 
 tags={
    Name= "ec2-pub"
 }
 count=2
 subnet_id=aws_subnet.pub-subnet-1.id  
 #The [count.index] form after one name only works if you rewrite the two subnets as one block with count = 2. Both ways give the same result, so keep your two blocks and use the list form.
  #subnet_id = [aws_subnet.pub-subnet-1.id, aws_subnet.pub-subnet-2.id][count.index]   # Server 0 takes subnet 1, server 1 takes subnet 2.

 vpc_security_group_ids= [aws_security_group.my-sg.id] 

#aws_lb         security_groups              the load balancer's argument
#aws_instance   vpc_security_group_ids       the server's argument; this is the one for a VPC
 
 user_data= file("userdata.sh")
}
resource "aws_instance" "myec-pr" {
 key_name= "ec2-kp-ashking"
 ami=var.ami
 instance_type="t3.micro"
 tags={
    Name= "ec2-pr"            #port opening for external traffic making ec2 ip public
 }
 count=2
 subnet_id=aws_subnet.pri-subnet.id
 user_data=file("userdata1.sh")
 vpc_security_group_ids=[aws_security_group.my-sg.id]   #vpc_security_group_ids was missed assuming not neede when subnet id is there

}


resource "aws_lb" "mylb" {         #resource type was wrong=aws_load_balancer
    name= "alb"  #name=lowercase
    load_balancer_type= "application"
    subnets=[aws_subnet.pub-subnet-1.id, aws_subnet.pub-subnet-2.id] #subnet id should be given
    internal= false      #could not remeber
    security_groups= [aws_security_group.my-sg.id]   #sg id is given
}
resource "aws_lb_target_group" "tg-1" {
    vpc_id= aws_vpc.myvpc.id     #need a perfection
    name="tg"
    protocol= "HTTP"  #" " required
    port= 80           #why port what it does and why ,, no ""

    health_check {
        path= "/"
        port="traffic-port"
    }
}

resource "aws_lb_target_group" "tg-2" {  #resource name was missed with aws_target_group
    vpc_id=aws_vpc.myvpc.id
    name= "tg-2"
    protocol= "HTTP"
    port=89  #no 89 in ""
    health_check {
        path= "/"
        port= "traffic-port"
    }
}

resource "aws_lb_target_group_attachment" "a-1"  {   #attachment was missed
 count=2
  target_group_arn= aws_lb_target_group.tg-1.arn
  target_id= aws_instance.myec[count.index].id
}
resource "aws_lb_target_group_attachment" "a-2"  {   #attachment was missed
  count=2
  target_group_arn= aws_lb_target_group.tg-2.arn  #target_group_arn was written as target_arn
  target_id= aws_instance.myec-pr[count.index].id  #[] for count.index
}


resource "aws_lb_listener" "s1" {
    # no name  name= lis-1
    port= 80
    protocol= "HTTP"
    load_balancer_arn= aws_lb.mylb.arn
    default_action {
        type= "forward" #type=forawrd was missed
        target_group_arn= aws_lb_target_group.tg-1.arn
    }
}

resource "aws_lb_listener" "s2" {
   #no name  -- name= lis-2
    port= 81
    protocol= "HTTP"
    load_balancer_arn= aws_lb.mylb.arn
    default_action {
        type= "forward"
        target_group_arn= aws_lb_target_group.tg-2.arn
    }
}

resource "aws_db_subnet_group" "db-subnet" {
    subnet_ids=aws_subnet.rds-subnet[*].id
    name= "db-subnet"
}

resource "aws_db_instance" "mydb" {
    identifier="mydb"
    engine="mysql"
    instance_class= "db.t3.micro"
    allocated_storage= 20
    db_name= "appdb"
    username= "admin"
    manage_master_user_password= true
    db_subnet_group_name= aws_db_subnet_group.db-subnet.name 
    vpc_security_group_ids= [aws_security_group.sg-rds.id]
    publicly_accessible= false
    skip_final_snapshot= true
    
}


