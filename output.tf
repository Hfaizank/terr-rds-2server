output "ami" {
    value= var.ami
}
output "instancetype" {
    value= local.instancetype
}
output "vpc" {
    value= var.dome
}
output "no-of-ec2" {
    value= length(aws_instance.myec) + length(aws_instance.myec-pr)
}

output "sg" {
    value= aws_security_group.my-sg #details
}

output "rds" {
    value= aws_db_instance.mydb.identifier
}
output "rds-type" {
    value= aws_db_instance.mydb.instance_class
}
output "sg-lb" {
    value= aws_lb.mylb.security_groups      #how to list out the attched secuority grp of load baalncer
}
output "rds-engine-arn" {
    value= aws_db_instance.mydb.arn
}
output "no-of-load-balancer" {
    value= length([aws_lb.mylb.id])
}
output "usr-data" {
    value= aws_instance.myec-pr[*].user_data
}
output "lb-listner" {
    value= aws_lb_listener.s2.default_action    #default action
}
output "no-of-listener" {
    value=length([aws_lb_listener.s2, aws_lb_listener.s1])
}

output "rds_availability-zone" {
    value=aws_subnet.rds-subnet[*].availability_zone
}